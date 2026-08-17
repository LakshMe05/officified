import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

class LostFoundItem {
  final String id;
  final String title;
  final String status;
  final String? category;
  final String? description;
  final String? location;
  final DateTime date;
  final String? imageUrl;
  final String? reportedBy;
  final String? contactInfo;

  LostFoundItem({
    required this.id,
    required this.title,
    required this.status,
    this.category,
    this.description,
    this.location,
    required this.date,
    this.imageUrl,
    this.reportedBy,
    this.contactInfo,
  });

  factory LostFoundItem.fromJson(Map<String, dynamic> json) {
    return LostFoundItem(
      id: json['id'],
      title: json['title'],
      status: json['status'],
      category: json['category'],
      description: json['description'],
      location: json['location'],
      date: DateTime.parse(json['date']),
      imageUrl: json['image_url'],
      reportedBy: json['reported_by'],
      contactInfo: json['contact_info'],
    );
  }
}

class LostFoundPage extends StatefulWidget {
  final String role;
  final String? userId; 
  
  const LostFoundPage({
    super.key, 
    required this.role,
    this.userId,
  });

  @override
  _LostFoundPageState createState() => _LostFoundPageState();
}

class _LostFoundPageState extends State<LostFoundPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<LostFoundItem> lostItems = [];
  List<LostFoundItem> foundItems = [];
  bool isLoading = true;
  String? selectedCategory;
  DateTime? selectedDate;
  String? selectedLocation;
  final supabase = Supabase.instance.client;
  
  final List<String> categories = [
    'Electronics', 
    'Accessories', 
    'Documents', 
    'Clothing', 
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() {
      isLoading = true;
    });
    
    try {
      final response = await supabase
          .from('lost_found_items')
          .select()
          .order('date', ascending: false);
      
      final items = (response as List).map((item) => LostFoundItem.fromJson(item)).toList();
      
      setState(() {
        lostItems = items.where((item) => item.status == 'Lost').toList();
        foundItems = items.where((item) => item.status == 'Found').toList();
        isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading items: $e')),
      );
      setState(() {
        isLoading = false;
      });
    }
  }

  List<LostFoundItem> _filterItems(List<LostFoundItem> items) {
    return items.where((item) {
      bool matchesCategory = selectedCategory == null || item.category == selectedCategory;
      bool matchesDate = selectedDate == null || 
          DateFormat('yyyy-MM-dd').format(item.date) == 
          DateFormat('yyyy-MM-dd').format(selectedDate!);
      bool matchesLocation = selectedLocation == null || 
        (item.location != null && item.location!.toLowerCase().contains(selectedLocation!.toLowerCase()));
    
    return matchesCategory && matchesDate && matchesLocation;
    }).toList();
  }

  void _showReportDialog(String status) {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final locationController = TextEditingController();
    final contactController = TextEditingController();
    String selectedItemCategory = categories.first;
    File? selectedImage;
    bool isUploading = false;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text('Report $status Item'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Title *'),
                  ),
                  DropdownButtonFormField<String>(
                    value: selectedItemCategory,
                    decoration: const InputDecoration(labelText: 'Category *'),
                    items: categories.map((category) {
                      return DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      );
                    }).toList(),
                    onChanged: (value) {
                      selectedItemCategory = value!;
                    },
                  ),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(labelText: 'Description'),
                    maxLines: 3,
                  ),
                  TextField(
                    controller: locationController,
                    decoration: const InputDecoration(labelText: 'Location'),
                  ),
                  TextField(
                    controller: contactController,
                    decoration: const InputDecoration(labelText: 'Contact Info *'),
                  ),
                  const SizedBox(height: 16),
                  
                  // Image upload section
                  const Text('Add Image', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  
                  if (selectedImage != null)
  Stack(
    alignment: Alignment.topRight,
    children: [
      Container(
        width: double.infinity,
        height: 150,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: kIsWeb 
            ? Image.network(
                // For web, we need to use a URL
                selectedImage!.path,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => 
                  const Icon(Icons.image_not_supported, size: 100, color: Colors.grey),
              )
            : Image.file(
                // For mobile, we can use File directly
                selectedImage!,
                fit: BoxFit.cover,
              ),
        ),
      ),
      IconButton(
        icon: const Icon(Icons.close, color: Colors.red),
        onPressed: () {
          setState(() {
            selectedImage = null;
          });
        },
      ),
    ],
  )
                  else
                    Container(
                      width: double.infinity,
                      height: 100,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image, size: 40, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('No image selected', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  
                  const SizedBox(height: 8),
                  
                 // Look for these buttons in the dialog content:
Row(
  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
  children: [
    OutlinedButton.icon(
      icon: const Icon(Icons.photo_camera),
      label: const Text('Camera'),
      onPressed: () async {
        final ImagePicker picker = ImagePicker();
        final XFile? image = await picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 800,
        );
        
        if (image != null) {
          setState(() {
            selectedImage = File(image.path);
          });
        }
      },
    ),
    OutlinedButton.icon(
      icon: const Icon(Icons.photo_library),
      label: const Text('Gallery'),
      onPressed: () async {
        final ImagePicker picker = ImagePicker();
        final XFile? image = await picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 800,
        );
        
        if (image != null) {
          setState(() {
            selectedImage = File(image.path);
          });
        }
      },
    ),
  ],
),
                  
                  const SizedBox(height: 10),
                  const Text('* Required fields', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isUploading ? null : () async {
                  if (titleController.text.isEmpty || contactController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please fill in all required fields')),
                    );
                    return;
                  }
                  
                  setState(() {
                    isUploading = true;
                  });
                  
                  try {
                    String? imageUrl;
                    
                    // Upload image if selected
                  // Inside the ElevatedButton's onPressed callback in _showReportDialog
// Look for this section:
// Upload image if selected
if (selectedImage != null) {
  // Generate a unique file name
  final timestamp = DateTime.now().millisecondsSinceEpoch;
  final fileName = 'lost_found_$timestamp.jpg';
  
  try {
    // Handle web and mobile platforms differently
    if (kIsWeb) {
      // For web platform
      // Convert File to Uint8List for web
      final bytes = await selectedImage!.readAsBytes();
      
      // Upload bytes for web platform
      await supabase.storage
        .from('lost_found_images')
        .uploadBinary(
          fileName,
          bytes,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false)
        );
    } else {
      // For mobile platforms - use original code
      await supabase.storage
        .from('lost_found_images')
        .upload(
          fileName,
          selectedImage!,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false)
        );
    }
    
    // Get public URL for the uploaded image
    imageUrl = supabase.storage
      .from('lost_found_images')
      .getPublicUrl(fileName);
      
  } catch (e) {
    print('Error uploading image: $e');
    // Rethrow to be caught by the outer try-catch
    rethrow;
  }
}
                    
                    // Insert item data
                    await supabase.from('lost_found_items').insert({
                      'title': titleController.text,
                      'status': status,
                      'category': selectedItemCategory,
                      'description': descriptionController.text,
                      'location': locationController.text,
                      'reported_by': widget.userId,
                      'contact_info': contactController.text,
                      'image_url': imageUrl,
                    });
                    
                    Navigator.pop(context);
                    _loadItems();
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Item reported successfully')),
                    );
                  } catch (e) {
                    setState(() {
                      isUploading = false;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error reporting item: $e')),
                    );
                  }
                },
                child: isUploading 
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Submit'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showItemDetails(LostFoundItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: Image.network(
                    item.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => 
                      const Icon(Icons.image_not_supported, size: 100, color: Colors.grey),
                  ),
                ),
              const SizedBox(height: 10),
              _detailRow('Status', item.status, 
                item.status == 'Lost' ? Colors.red : Colors.green),
              _detailRow('Category', item.category ?? 'Not specified'),
              _detailRow('Description', item.description ?? 'No description provided'),
              _detailRow('Location', item.location ?? 'Not specified'),
              _detailRow('Date', DateFormat('MMM dd, yyyy').format(item.date)),
              _detailRow('Contact', item.contactInfo ?? 'Not provided'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (widget.role == 'admin' || item.reportedBy == widget.userId)
            TextButton(
              onPressed: () async {
                try {
                  // Delete image from storage if exists
                  if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
                    // Extract the filename from the URL
                    final uri = Uri.parse(item.imageUrl!);
                    final pathSegments = uri.pathSegments;
                    if (pathSegments.isNotEmpty) {
                      final fileName = pathSegments.last;
                      await supabase.storage
                        .from('lost_found_images')
                        .remove([fileName]);
                    }
                  }
                  
                  // Delete item record
                  await supabase
                      .from('lost_found_items')
                      .delete()
                      .eq('id', item.id);
                  
                  Navigator.pop(context);
                  _loadItems();
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Item deleted successfully')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error deleting item: $e')),
                  );
                }
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          if (item.status == 'Lost' && (widget.role == 'admin' || item.reportedBy == widget.userId))
            TextButton(
              onPressed: () async {
                try {
                  await supabase
                      .from('lost_found_items')
                      .update({'status': 'Found'})
                      .eq('id', item.id);
                  
                  Navigator.pop(context);
                  _loadItems();
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Item marked as Found')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error updating item: $e')),
                  );
                }
              },
              child: const Text('Mark as Found', style: TextStyle(color: Colors.green)),
            ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, [Color? valueColor]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: valueColor),
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Filter Items'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Category Filter
                DropdownButtonFormField<String?>(
                  value: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All Categories'),
                    ),
                    ...categories.map((category) {
                      return DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      );
                    }),
                  ],
                  onChanged: (value) {
                    setState(() {
                      selectedCategory = value;
                    });
                  },
                ),
                
                // Date Filter
                ListTile(
                  title: const Text('Filter by date'),
                  subtitle: selectedDate != null 
                      ? Text(DateFormat('MMM dd, yyyy').format(selectedDate!))
                      : const Text('No date selected'),
                  trailing: selectedDate != null 
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              selectedDate = null;
                            });
                          },
                        )
                      : null,
                  onTap: () async {
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    
                    if (pickedDate != null) {
                      setState(() {
                        selectedDate = pickedDate;
                      });
                    }
                  },
                ),
                
                // Location Filter
                TextField(
                  decoration: const InputDecoration(labelText: 'Location'),
                  onChanged: (value) {
                    setState(() {
                      selectedLocation = value.isEmpty ? null : value;
                    });
                  },
                  controller: TextEditingController(text: selectedLocation ?? ''),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  // Reset all filters
                  setState(() {
                    selectedCategory = null;
                    selectedDate = null;
                    selectedLocation = null;
                  });
                },
                child: const Text('Reset'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  this.setState(() {}); // Refresh the UI with filters applied
                },
                child: const Text('Apply'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredLostItems = _filterItems(lostItems);
    final filteredFoundItems = _filterItems(foundItems);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text("Lost & Found"),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadItems,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: "Lost (${filteredLostItems.length})"),
            Tab(text: "Found (${filteredFoundItems.length})"),
          ],
          indicatorColor: Colors.purple,
          labelColor: Colors.purple,
          unselectedLabelColor: Colors.grey,
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // Lost Items List
                buildItemList(
                  filteredLostItems,
                  Icons.search,
                  Colors.red,
                ),
                
                // Found Items List
                buildItemList(
                  filteredFoundItems,
                  Icons.check_circle,
                  Colors.green,
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          String status = _tabController.index == 0 ? 'Lost' : 'Found';
          _showReportDialog(status);
        },
        backgroundColor: Colors.purple,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget buildItemList(List<LostFoundItem> items, IconData icon, Color iconColor) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox, size: 64, color: Colors.grey.withOpacity(0.5)),
            const SizedBox(height: 16),
            const Text(
              "No items found",
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            if (selectedCategory != null || selectedDate != null || selectedLocation != null)
              TextButton(
                onPressed: () {
                  setState(() {
                    selectedCategory = null;
                    selectedDate = null;
                    selectedLocation = null;
                  });
                },
                child: const Text("Clear filters"),
              ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: ListTile(
            title: Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.category != null)
                  Text("Category: ${item.category}"),
                if (item.location != null)
                  Text("Location: ${item.location}"),
                Text("Date: ${DateFormat('MMM dd, yyyy').format(item.date)}"),
              ],
            ),
            leading: CircleAvatar(
              backgroundColor: iconColor.withOpacity(0.2),
              child: Icon(icon, color: iconColor),
            ),
            // Show a camera icon if the item has an image
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                  const Icon(Icons.image, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_ios, size: 16),
              ],
            ),
            onTap: () => _showItemDetails(item),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}