import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../documents/template_service.dart';

class TemplateManagementScreen extends StatefulWidget {
  const TemplateManagementScreen({super.key});

  @override
  State<TemplateManagementScreen> createState() => _TemplateManagementScreenState();
}

class _TemplateManagementScreenState extends State<TemplateManagementScreen> 
    with SingleTickerProviderStateMixin {
  Future<List<Map<String, dynamic>>> _templatesFuture = Future.value([]);
  final String _userRole = 'Staff';
  late AnimationController _fabAnimationController;
  final ScrollController _scrollController = ScrollController();
  bool _showFab = true;

  Widget _ShimmerLoader() => SizedBox(
    width: 80,
    height: 80,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
        ),
        Positioned.fill(
          child: CircularProgressIndicator(
            color: Colors.grey.shade100,
            strokeWidth: 2,
          ).animate(onPlay: (controller) => controller.repeat())
            .shimmer(duration: 1500.ms),
        ),
      ],
    ),
  );

  @override
  void initState() {
    super.initState();
    _templatesFuture = Provider.of<TemplateService>(context, listen: false)
        .getTemplates(_userRole);

    _fabAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    
    _scrollController.addListener(_handleScroll);
  }

  void _handleScroll() {
    if (_scrollController.position.userScrollDirection == ScrollDirection.reverse) {
      if (_showFab) {
        setState(() {
          _showFab = false;
          _fabAnimationController.reverse();
        });
      }
    } else if (_scrollController.position.userScrollDirection == ScrollDirection.forward) {
      if (!_showFab) {
        setState(() {
          _showFab = true;
          _fabAnimationController.forward();
        });
      }
    }
  }

  @override
  void dispose() {
    _fabAnimationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refreshTemplates() async {
    try {
      final templateService = Provider.of<TemplateService>(context, listen: false);
      _templatesFuture = templateService.getTemplates(_userRole);
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    final primaryGradient = const LinearGradient(
      colors: [
        Color.fromARGB(255, 27, 154, 112),
        Color.fromARGB(255, 39, 176, 153),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/background.jpg'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black12,
            BlendMode.darken,
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          systemOverlayStyle: SystemUiOverlayStyle.light,
          title: const Text('Document Templates')
              .animate()
              .fadeIn(duration: 600.ms, curve: Curves.easeOutQuad)
              .slide(begin: const Offset(0, -0.2)),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _refreshTemplates,
            ).animate().fadeIn(delay: 200.ms),
          ],
          elevation: 0,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: primaryGradient,
            ),
          ),
          foregroundColor: Colors.white,
        ),
        floatingActionButton: _userRole == 'Staff' 
            ? ScaleTransition(
                scale: _fabAnimationController,
                child: FloatingActionButton.extended(
                  onPressed: () => _showAddTemplateDialog(context),
                  label: const Text('Add Template'),
                  icon: const Icon(Icons.add_rounded),
                  backgroundColor: const Color(0xFF9C27B0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ).animate()
                    .fadeIn(delay: 300.ms)
                    .move(begin: const Offset(0, 1)),
              )
            : null,
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.03),
                Colors.black.withOpacity(0.1),
              ],
            ),
          ),
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _templatesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _ShimmerLoader(),
                      const SizedBox(height: 24),
                      const Text('Loading templates...')
                          .animate(delay: 300.ms)
                          .fadeIn()
                          .shimmer(),
                    ],
                  ),
                );
              }

              if (snapshot.hasError) {
                return _buildErrorState(context, theme, snapshot.error.toString());
              }

              final documentTemplates = snapshot.data ?? [];

              if (documentTemplates.isEmpty) {
                return _buildEmptyState(context, theme);
              }

              return _buildTemplateList(context, documentTemplates);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, ThemeData theme, String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, 
            size: 64, 
            color: theme.colorScheme.error)
              .animate()
              .shake(),
          const SizedBox(height: 16),
          Text(
            'Error loading templates',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _refreshTemplates,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_open,
            size: 80,
            color: Colors.grey.shade400,
          ).animate().scale(),
          const SizedBox(height: 16),
          Text(
            'No templates available',
            style: theme.textTheme.titleMedium,
          ),
          if (_userRole == 'Staff') ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _showAddTemplateDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Add Your First Template'),
            ).animate().moveY(),
          ],
        ],
      ),
    );
  }

  Widget _buildTemplateList(BuildContext context, List<Map<String, dynamic>> templates) {
    return RefreshIndicator.adaptive(
      onRefresh: _refreshTemplates,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: templates.length,
        itemBuilder: (context, index) {
          final template = templates[index];
          return Animate(
            effects: const [
              FadeEffect(duration: Duration(milliseconds: 400)),
              SlideEffect(
                begin: Offset(0, 0.2),
                curve: Curves.easeOutQuad,
              ),
            ],
            child: _buildTemplateCard(context, template),
          ).animate(
            delay: (index * 100).ms,
          );
        },
      ),
    );
  }

  Widget _buildTemplateCard(BuildContext context, Map<String, dynamic> template) {
    final theme = Theme.of(context);
    final templateName = template['name']?.toString() ?? 'Untitled Template';
    final formUrl = template['google_form_url']?.toString() ?? '';
    final templateId = template['id']?.toString() ?? '';
    final allowedRoles = (template['allowed_roles'] as List<dynamic>?)
        ?.map((role) => role.toString().capitalize())
        .join(', ') ?? '';

    final createdAt = template['created_at'] != null
        ? DateTime.parse(template['created_at'].toString())
        : null;
    final formattedDate = createdAt != null
        ? '${createdAt.day}/${createdAt.month}/${createdAt.year}'
        : 'Unknown date';

    final cardGradient = LinearGradient(
      colors: [
        theme.colorScheme.surface.withOpacity(0.9),
        theme.colorScheme.surface.withOpacity(0.7),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    final colorSeed = templateName.hashCode % 360;
    final templateColor = HSLColor.fromAHSL(
      1.0, 
      colorSeed.toDouble(), 
      0.7,
      theme.brightness == Brightness.dark ? 0.3 : 0.85,
    ).toColor();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      color: Colors.white.withOpacity(0.9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _launchGoogleForm(formUrl),
        hoverColor: theme.colorScheme.primary.withOpacity(0.05),
        child: Container(
          decoration: BoxDecoration(
            gradient: cardGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            templateColor,
                            templateColor.withOpacity(0.7),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.description_rounded,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            templateName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          if (formUrl.isNotEmpty)
                            Text(
                              formUrl,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(0.7),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    if (_userRole == 'Staff')
                      IconButton(
                        icon: Icon(Icons.more_vert_rounded,
                          color: theme.colorScheme.onSurface.withOpacity(0.6)),
                        onPressed: () => _showCardMenu(context, templateId, template),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(color: theme.dividerColor.withOpacity(0.1)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Chip(
                      avatar: const Icon(Icons.timer_outlined, size: 16),
                      label: Text(formattedDate),
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    ),
                    if (allowedRoles.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        children: allowedRoles.split(', ').map((role) => Chip(
                          label: Text(role),
                          backgroundColor: theme.colorScheme.secondaryContainer,
                        )).toList(),
                      ),
                  ],
                ),
                if (formUrl.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () => _launchGoogleForm(formUrl),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text('Open Form'),
                      style: FilledButton.styleFrom(
                        backgroundColor: templateColor,
                        foregroundColor: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ).animate().scale(
      delay: 100.ms,
      curve: Curves.easeOutBack,
    );
  }

  void _showCardMenu(BuildContext context, String templateId, Map<String, dynamic> template) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit),
            title: const Text('Edit'),
            onTap: () {
              Navigator.pop(context);
              _showEditTemplateDialog(context, template);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text('Delete', style: TextStyle(color: Colors.red)),
            onTap: () {
              Navigator.pop(context);
              _deleteTemplate(context, templateId);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _launchGoogleForm(String url) async {
    if (url.isEmpty) return;
    
    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch form')),
        );
      }
    }
  }

  void _showAddTemplateDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => TemplateDialog(
        onSave: (template) async {
          try {
            final templateService = Provider.of<TemplateService>(context, listen: false);
            await templateService.addTemplate(template);
            if (!mounted) return;
            _refreshTemplates();
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Template added')),
            );
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error: $e')),
            );
          }
        },
      ),
    );
  }

  void _showEditTemplateDialog(BuildContext context, Map<String, dynamic> template) {
    showDialog(
      context: context,
      builder: (context) => TemplateDialog(
        template: template,
        onSave: (updatedTemplate) async {
          try {
            final templateService = Provider.of<TemplateService>(context, listen: false);
            await templateService.updateTemplate(
              template['id']?.toString() ?? '',
              updatedTemplate,
            );
            if (!mounted) return;
            _refreshTemplates();
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Template updated')),
            );
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error: $e')),
            );
          }
        },
      ),
    );
  }

  Future<void> _deleteTemplate(BuildContext context, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this template?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final templateService = Provider.of<TemplateService>(context, listen: false);
        await templateService.deleteTemplate(id);
        _refreshTemplates();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Template deleted')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
}

class TemplateDialog extends StatefulWidget {
  final Map<String, dynamic>? template;
  final Function(Map<String, dynamic>) onSave;

  const TemplateDialog({
    super.key,
    this.template,
    required this.onSave,
  });

  @override
  State<TemplateDialog> createState() => _TemplateDialogState();
}

class _TemplateDialogState extends State<TemplateDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late String _googleFormUrl;
  final List<String> _allowedRoles = [];

  @override
  void initState() {
    super.initState();
    _name = widget.template?['name'] ?? '';
    _googleFormUrl = widget.template?['google_form_url'] ?? '';
    _allowedRoles.addAll(
      (widget.template?['allowed_roles'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.template == null ? 'Add Template' : 'Edit Template'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: _name,
                decoration: const InputDecoration(labelText: 'Template Name'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
                onSaved: (value) => _name = value ?? '',
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _googleFormUrl,
                decoration: const InputDecoration(labelText: 'Google Form URL'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
                onSaved: (value) => _googleFormUrl = value ?? '',
              ),
              const SizedBox(height: 16),
              const Text('Who can access this template?'),
              Wrap(
                spacing: 8,
                children: ['Student', 'Faculty', 'Parent', 'Staff'].map((role) {
                  final isSelected = _allowedRoles.contains(role);
                  return FilterChip(
                    label: Text(role),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _allowedRoles.add(role);
                        } else {
                          _allowedRoles.remove(role);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              _formKey.currentState!.save();
              if (_allowedRoles.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Select at least one role')),
                );
                return;
              }
              widget.onSave({
                'name': _name,
                'google_form_url': _googleFormUrl,
                'allowed_roles': _allowedRoles,
              });
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}

extension ColorExtension on Color {
  Color darken([double amount = .1]) {
    assert(amount >= 0 && amount <= 1);
    final hsl = HSLColor.fromColor(this);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }
}