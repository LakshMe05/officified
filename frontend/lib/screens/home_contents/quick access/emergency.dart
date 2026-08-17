import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/theme_utils.dart';
import 'dart:async';

final supabase = Supabase.instance.client;

class EmergencyMedicinePage extends StatefulWidget {
  final String role;
  
  const EmergencyMedicinePage({super.key, required this.role});

  @override
  State<EmergencyMedicinePage> createState() => _EmergencyMedicinePageState();
}

class _EmergencyMedicinePageState extends State<EmergencyMedicinePage> {
  List<Map<String, dynamic>> _medicineInventory = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'All Categories';
  List<String> _categories = ['All Categories'];
  final StreamController<List<Map<String, dynamic>>> _streamController = 
      StreamController<List<Map<String, dynamic>>>.broadcast();

  @override
  void initState() {
    super.initState();
    _fetchMedicineInventory();
    _setupRealtimeSubscription();
  }

  @override
  void dispose() {
    _streamController.close();
    super.dispose();
  }

  void _setupRealtimeSubscription() {
    supabase
      .channel('medicine_inventory_changes')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'medicine_inventory',
        callback: (payload) {
          _fetchMedicineInventory();
        },
      )
      .subscribe();
  }

  Future<void> _fetchMedicineInventory() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final response = await supabase
          .from('medicine_inventory')
          .select()
          .order('name');

      List<Map<String, dynamic>> medicineList = List<Map<String, dynamic>>.from(response);
      
      Set<String> categorySet = {'All Categories'};
      for (var medicine in medicineList) {
        categorySet.add(medicine['category'] as String);
      }
      
      setState(() {
        _medicineInventory = medicineList;
        _categories = categorySet.toList()..sort();
        _isLoading = false;
      });
      
      _streamController.add(medicineList);
    } catch (error) {
      setState(() {
        _isLoading = false;
      });
      _showErrorMessage('Failed to load medicine inventory: $error');
    }
  }

  List<Map<String, dynamic>> _getFilteredMedicines() {
    return _medicineInventory.where((medicine) {
      final matchesSearch = medicine['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory = _selectedCategory == 'All Categories' || medicine['category'] == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  Future<void> _addMedicine() async {
    try {
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => MedicineDialog(
          mode: 'add',
          categories: _categories.where((cat) => cat != 'All Categories').toList(),
        ),
      );

      if (result == null) return;
      
      final name = result['name'];
      final category = result['category'];
      final quantity = result['quantity'];
      final expiryDate = result['expiry_date'];
      
      if (name == null || name.toString().trim().isEmpty) {
        throw Exception("Medicine name is required");
      }
      
      if (category == null || category.toString().trim().isEmpty) {
        throw Exception("Category is required");
      }
      
      final medicineData = {
        'name': name,
        'category': category,
        'quantity': quantity,
        'expiry_date': expiryDate,
      };
      
      await supabase.from('medicine_inventory').insert(medicineData);
      _showSuccessMessage('Medicine added successfully');
      _fetchMedicineInventory();
    } catch (error) {
      _showErrorMessage('Failed to add medicine: $error');
    }
  }

  Future<void> _editMedicine(Map<String, dynamic> medicine) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => MedicineDialog(
        mode: 'edit',
        medicine: medicine,
        categories: _categories.where((cat) => cat != 'All Categories').toList(),
      ),
    );

    if (result != null) {
      try {
        await supabase
            .from('medicine_inventory')
            .update({
              'name': result['name'],
              'category': result['category'],
              'quantity': result['quantity'],
              'expiry_date': result['expiry_date'],
              'updated_by': supabase.auth.currentUser?.id,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', medicine['id']);

        _showSuccessMessage('Medicine updated successfully');
        _fetchMedicineInventory();
      } catch (error) {
        _showErrorMessage('Failed to update medicine: $error');
      }
    }
  }

  Future<void> _deleteMedicine(String id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Text('Are you sure you want to delete $name from inventory?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await supabase.from('medicine_inventory').delete().eq('id', id);
        _showSuccessMessage('Medicine deleted successfully');
        _fetchMedicineInventory();
      } catch (error) {
        _showErrorMessage('Failed to delete medicine: $error');
      }
    }
  }

  Future<void> _updateQuantity(String id, int currentQuantity, String name) async {
    final result = await showDialog<int>(
      context: context,
      builder: (context) => UpdateQuantityDialog(
        currentQuantity: currentQuantity, 
        medicineName: name
      ),
    );

    if (result != null) {
      try {
        await supabase
            .from('medicine_inventory')
            .update({
              'quantity': result,
              'updated_by': supabase.auth.currentUser?.id,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', id);

        _showSuccessMessage('Quantity updated successfully');
        _fetchMedicineInventory();
      } catch (error) {
        _showErrorMessage('Failed to update quantity: $error');
      }
    }
  }

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredMedicines = _getFilteredMedicines();
    final lowStockItems = _medicineInventory.where((medicine) => medicine['quantity'] < 10).length;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency Medicine Inventory'),
        backgroundColor: ThemeUtils.getRoleColor(widget.role),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _fetchMedicineInventory,
            child: Column(
              children: [
                _buildHeader(lowStockItems),
                _buildFilters(),
                Expanded(
                  child: _medicineInventory.isEmpty
                    ? const Center(child: Text('No medicines in inventory'))
                    : filteredMedicines.isEmpty
                      ? const Center(child: Text('No medicines match your search'))
                      : _buildMedicineList(filteredMedicines),
                ),
              ],
            ),
          ),
      floatingActionButton: ['Admin', 'Faculty', 'Staff'].contains(widget.role)
        ? FloatingActionButton(
            onPressed: _addMedicine,
            backgroundColor: ThemeUtils.getRoleColor(widget.role),
            child: const Icon(Icons.add),
          )
        : null,
    );
  }

  Widget _buildHeader(int lowStockItems) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThemeUtils.getRoleColor(widget.role).withOpacity(0.1),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Emergency Medicine Dashboard',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildInfoCard(
                'Total Medicines',
                _medicineInventory.length.toString(),
                Icons.medication,
                Colors.blue,
              ),
              const SizedBox(width: 10),
              _buildInfoCard(
                'Low Stock Alert',
                lowStockItems.toString(),
                Icons.warning_amber,
                lowStockItems > 0 ? Colors.red : Colors.green,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'Search medicines...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _categories.map((category) {
                final isSelected = _selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = selected ? category : 'All Categories';
                      });
                    },
                    selectedColor: ThemeUtils.getRoleColor(widget.role).withOpacity(0.2),
                    backgroundColor: Colors.grey[200],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicineList(List<Map<String, dynamic>> medicines) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: medicines.length,
      itemBuilder: (context, index) {
        final medicine = medicines[index];
        final expiryDate = DateTime.parse(medicine['expiry_date']);
        final isExpiringSoon = expiryDate.difference(DateTime.now()).inDays < 30;
        final isExpired = expiryDate.isBefore(DateTime.now());
        final isLowStock = medicine['quantity'] < 10;
        
        Color statusColor = Colors.green;
        String statusText = "In Stock";
        
        if (isExpired) {
          statusColor = Colors.red;
          statusText = "Expired";
        } else if (isExpiringSoon) {
          statusColor = Colors.orange;
          statusText = "Expiring Soon";
        } else if (isLowStock) {
          statusColor = Colors.amber;
          statusText = "Low Stock";
        }
        
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isLowStock || isExpiringSoon || isExpired
                ? BorderSide(color: statusColor, width: 1)
                : BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        medicine['name'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: statusColor),
                      ),
                      child: Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildInfoBadge(
                      'Category',
                      medicine['category'],
                      Icons.category,
                      Colors.purple,
                    ),
                    const SizedBox(width: 8),
                    _buildInfoBadge(
                      'Quantity',
                      medicine['quantity'].toString(),
                      Icons.medication_outlined,
                      isLowStock ? Colors.red : Colors.blue,
                    ),
                    const SizedBox(width: 8),
                    _buildInfoBadge(
                      'Expires',
                      _formatDate(medicine['expiry_date']),
                      Icons.event,
                      isExpired ? Colors.red : (isExpiringSoon ? Colors.orange : Colors.green),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ['Admin', 'Faculty', 'Staff'].contains(widget.role)
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            icon: const Icon(Icons.sync, size: 18),
                            label: const Text('Update Qty'),
                            onPressed: () => _updateQuantity(
                              medicine['id'],
                              medicine['quantity'],
                              medicine['name'],
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            icon: const Icon(Icons.edit, size: 18),
                            label: const Text('Edit'),
                            onPressed: () => _editMedicine(medicine),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                            label: const Text('Delete', style: TextStyle(color: Colors.red)),
                            onPressed: () => _deleteMedicine(
                              medicine['id'],
                              medicine['name'],
                            ),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoBadge(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      color: color,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 12,
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String dateString) {
    final date = DateTime.parse(dateString);
    return '${date.day}/${date.month}/${date.year}';
  }
}

class MedicineDialog extends StatefulWidget {
  final String mode;
  final Map<String, dynamic>? medicine;
  final List<String> categories;

  const MedicineDialog({
    super.key,
    required this.mode,
    this.medicine,
    required this.categories,
  });

  @override
  State<MedicineDialog> createState() => _MedicineDialogState();
}

class _MedicineDialogState extends State<MedicineDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _category = '';
  final _quantityController = TextEditingController();
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 365));
  bool _isNewCategory = false;
  final _newCategoryController = TextEditingController();

  @override
  void initState() {
    super.initState();
    
    if (widget.mode == 'edit' && widget.medicine != null) {
      _nameController.text = widget.medicine!['name'];
      _category = widget.medicine!['category'];
      _quantityController.text = widget.medicine!['quantity'].toString();
      _expiryDate = DateTime.parse(widget.medicine!['expiry_date']);
    } else {
      if (widget.categories.isNotEmpty) {
        _category = widget.categories.first;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _newCategoryController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null && picked != _expiryDate) {
      setState(() {
        _expiryDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.mode == 'add' ? 'Add' : 'Edit'} Medicine'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Medicine Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter medicine name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              if (!_isNewCategory) ...[
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  value: _category.isNotEmpty && widget.categories.contains(_category) 
                      ? _category 
                      : (widget.categories.isNotEmpty ? widget.categories.first : null),
                  items: [
                    ...widget.categories.map((category) => DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    )),
                    const DropdownMenuItem(
                      value: '_new_',
                      child: Text('+ Add New Category'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == '_new_') {
                      setState(() {
                        _isNewCategory = true;
                      });
                    } else {
                      setState(() {
                        _category = value!;
                      });
                    }
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select a category';
                    }
                    return null;
                  },
                ),
              ] else ...[
                TextFormField(
                  controller: _newCategoryController,
                  decoration: InputDecoration(
                    labelText: 'New Category',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        setState(() {
                          _isNewCategory = false;
                          _newCategoryController.clear();
                        });
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter category name';
                    }
                    return null;
                  },
                ),
              ],
              
              const SizedBox(height: 16),
              TextFormField(
                controller: _quantityController,
                decoration: const InputDecoration(
                  labelText: 'Quantity',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter quantity';
                  }
                  if (int.tryParse(value) == null || int.parse(value) < 0) {
                    return 'Please enter a valid quantity';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => _selectDate(context),
                child: AbsorbPointer(
                  child: TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Expiry Date',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    controller: TextEditingController(
                      text: '${_expiryDate.day}/${_expiryDate.month}/${_expiryDate.year}',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final result = {
                'name': _nameController.text.trim(),
                'category': _isNewCategory ? _newCategoryController.text.trim() : _category,
                'quantity': int.parse(_quantityController.text.trim()),
                'expiry_date': _expiryDate.toIso8601String(),
              };
              Navigator.of(context).pop(result);
            }
          },
          child: Text(widget.mode == 'add' ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}

class UpdateQuantityDialog extends StatefulWidget {
  final int currentQuantity;
  final String medicineName;

  const UpdateQuantityDialog({
    super.key,
    required this.currentQuantity,
    required this.medicineName,
  });

  @override
  State<UpdateQuantityDialog> createState() => _UpdateQuantityDialogState();
}

class _UpdateQuantityDialogState extends State<UpdateQuantityDialog> {
  late TextEditingController _quantityController;
  String _operation = 'set';

  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController(text: widget.currentQuantity.toString());
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Update ${widget.medicineName} Quantity'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Current Quantity: ${widget.currentQuantity}'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment<String>(
                      value: 'set',
                      label: Text('Set'),
                      icon: Icon(Icons.edit),
                    ),
                    ButtonSegment<String>(
                      value: 'add',
                      label: Text('Add'),
                      icon: Icon(Icons.add),
                    ),
                    ButtonSegment<String>(
                      value: 'remove',
                      label: Text('Remove'),
                      icon: Icon(Icons.remove),
                    ),
                  ],
                  selected: {_operation},
                  onSelectionChanged: (Set<String> newSelection) {
                    setState(() {
                      _operation = newSelection.first;
                      if (_operation != 'set') {
                        _quantityController.text = '0';
                      } else {
                        _quantityController.text = widget.currentQuantity.toString();
                      }
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _quantityController,
            decoration: InputDecoration(
              labelText: _getOperationLabel(),
              border: const OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 8),
          Text(
            _getFinalQuantityText(),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final inputValue = int.tryParse(_quantityController.text) ?? 0;
            int finalQuantity;
            
            switch (_operation) {
              case 'add':
                finalQuantity = widget.currentQuantity + inputValue;
                break;
              case 'remove':
                finalQuantity = widget.currentQuantity - inputValue;
                if (finalQuantity < 0) finalQuantity = 0;
                break;
              case 'set':
              default:
                finalQuantity = inputValue;
                break;
            }
            
            Navigator.of(context).pop(finalQuantity);
          },
          child: const Text('Update'),
        ),
      ],
    );
  }
  
  String _getOperationLabel() {
    switch (_operation) {
      case 'add':
        return 'Quantity to Add';
      case 'remove':
        return 'Quantity to Remove';
      case 'set':
      default:
        return 'New Quantity';
    }
  }
  
  String _getFinalQuantityText() {
    try {
      final inputValue = int.tryParse(_quantityController.text) ?? 0;
      int finalQuantity;
      
      switch (_operation) {
        case 'add':
          finalQuantity = widget.currentQuantity + inputValue;
          break;
        case 'remove':
          finalQuantity = widget.currentQuantity - inputValue;
          if (finalQuantity < 0) finalQuantity = 0;
          break;
        case 'set':
        default:
          finalQuantity = inputValue;
          break;
      }
      
      return 'Final quantity will be: $finalQuantity';
    } catch (_) {
      return 'Please enter a valid number';
    }
  }
}