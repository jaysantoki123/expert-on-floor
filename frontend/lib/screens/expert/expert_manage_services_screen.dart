import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/expert_service_model.dart';
import '../../providers/expert_services_provider.dart';

class ExpertServiceItem {
  final String id;
  String title;
  String description;
  int durationMinutes;
  double price;
  String category;
  bool isActive;
  IconData icon;
  List<String> deliverables;

  ExpertServiceItem({
    required this.id,
    required this.title,
    required this.description,
    required this.durationMinutes,
    required this.price,
    required this.category,
    required this.isActive,
    required this.icon,
    required this.deliverables,
  });

  factory ExpertServiceItem.fromPackage(ExpertServicePackage p) {
    IconData icon;
    switch (p.category.toLowerCase()) {
      case 'technical':
        icon = Icons.code_rounded;
        break;
      case 'interview':
        icon = Icons.psychology_rounded;
        break;
      case 'career':
        icon = Icons.description_rounded;
        break;
      default:
        icon = Icons.person_pin_rounded;
    }
    return ExpertServiceItem(
      id: p.id,
      title: p.title,
      description: p.description,
      durationMinutes: p.durationMinutes,
      price: p.price,
      category: p.category,
      isActive: p.isActive,
      icon: icon,
      deliverables: p.deliverables,
    );
  }

  ExpertServicePackage toPackage() {
    return ExpertServicePackage(
      id: id,
      title: title,
      description: description,
      durationMinutes: durationMinutes,
      price: price,
      category: category,
      isActive: isActive,
      deliverables: deliverables,
    );
  }
}

class ExpertManageServicesScreen extends StatefulWidget {
  const ExpertManageServicesScreen({super.key});

  @override
  State<ExpertManageServicesScreen> createState() =>
      _ExpertManageServicesScreenState();
}

class _ExpertManageServicesScreenState
    extends State<ExpertManageServicesScreen> {
  String _selectedCategory = 'All';
  final List<String> _categories = [
    'All',
    'Mentorship',
    'Technical',
    'Interview',
    'Career',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ExpertServicesProvider>().fetchServices();
    });
  }

  @override
  Widget build(BuildContext context) {
    final servicesProvider = context.watch<ExpertServicesProvider>();
    final effectiveServices = servicesProvider.services
        .map((p) => ExpertServiceItem.fromPackage(p))
        .toList();

    final filteredServices = _selectedCategory == 'All'
        ? effectiveServices
        : effectiveServices
            .where((s) => s.category.toLowerCase() == _selectedCategory.toLowerCase())
            .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.ink, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Services & Pricing',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.add_rounded,
                  color: AppColors.primary, size: 22),
            ),
            tooltip: 'Add Service',
            onPressed: () => _openServiceForm(context),
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.line, height: 1),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top Summary Card
            _buildSummaryBanner(servicesProvider.services),

            // Category Filter Chips
            _buildCategoryTabs(),

            // Services List, Loading, Error, or Empty
            Expanded(
              child: RefreshIndicator(
                onRefresh: () =>
                    context.read<ExpertServicesProvider>().fetchServices(),
                color: AppColors.primary,
                child: _buildContent(servicesProvider, filteredServices),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openServiceForm(context),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add New Service',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        elevation: 3,
      ),
    );
  }

  Widget _buildSummaryBanner(List<ExpertServicePackage> services) {
    final activeCount = services.where((s) => s.isActive).length;
    final totalCount = services.length;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF009D45), Color(0xFF007A35)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.workspace_premium_rounded,
                color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Mentorship Catalog',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$activeCount of $totalCount services active and bookable by learners',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs() {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected = _selectedCategory == cat;
          return FilterChip(
            label: Text(cat),
            selected: isSelected,
            onSelected: (val) {
              setState(() => _selectedCategory = cat);
            },
            backgroundColor: Colors.white,
            selectedColor: AppColors.primarySoft,
            side: BorderSide(
              color: isSelected ? AppColors.primary : AppColors.line,
              width: 1,
            ),
            labelStyle: TextStyle(
              color: isSelected ? AppColors.primary : AppColors.ink,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            showCheckmark: false,
          );
        },
      ),
    );
  }

  Widget _buildContent(
    ExpertServicesProvider provider,
    List<ExpertServiceItem> filteredServices,
  ) {
    if (provider.isLoading && provider.services.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (provider.errorMessage != null && provider.services.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: Colors.redAccent, size: 48),
              const SizedBox(height: 12),
              const Text(
                'Failed to load services',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                provider.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => provider.fetchServices(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.services.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.design_services_outlined,
                    size: 44, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              const Text(
                'No services created yet',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Create packages to let learners book personalized 1:1 sessions, reviews, or consultations.',
                textAlign: TextAlign.center,
                style:
                    TextStyle(fontSize: 13, color: AppColors.muted, height: 1.4),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => _openServiceForm(context),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Add Service'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (filteredServices.isEmpty) {
      return _buildEmptyFilteredState();
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      itemCount: filteredServices.length,
      separatorBuilder: (context, index) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final service = filteredServices[index];
        return _buildServiceCard(service);
      },
    );
  }

  Widget _buildEmptyFilteredState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.category_outlined,
                  size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Services Found',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'There are no services matching this category filter.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceCard(ExpertServiceItem service) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: service.isActive
              ? AppColors.line
              : AppColors.line.withValues(alpha: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category Badge & Status Switch
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    service.category,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded,
                        size: 13, color: AppColors.muted),
                    const SizedBox(width: 4),
                    Text(
                      '${service.durationMinutes} mins',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  service.isActive ? 'Active' : 'Paused',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: service.isActive
                        ? const Color(0xFF22C55E)
                        : AppColors.muted,
                  ),
                ),
                const SizedBox(width: 6),
                Transform.scale(
                  scale: 0.8,
                  child: Switch(
                    value: service.isActive,
                    activeThumbColor: AppColors.primary,
                    onChanged: (val) async {
                      final provider = context.read<ExpertServicesProvider>();
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      await provider.toggleActive(service.id);
                      final err = provider.errorMessage;
                      scaffoldMessenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            err != null
                                ? 'Failed to update status: $err'
                                : (val
                                    ? '${service.title} is now active'
                                    : '${service.title} is now paused'),
                          ),
                          backgroundColor:
                              err != null ? Colors.redAccent : null,
                          duration: const Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Service Title & Price
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(service.icon, color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₹${service.price.toInt()}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Description
            Text(
              service.description,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),

            // Deliverables Checklist
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'What the learner gets:',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...service.deliverables.map(
                    (d) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 14, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              d,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.ink,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Actions row: Edit & Delete
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _openServiceForm(context, service: service),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit Details'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: Colors.redAccent, size: 20),
                  tooltip: 'Delete Service',
                  onPressed: () => _confirmDeleteService(service),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openServiceForm(BuildContext context, {ExpertServiceItem? service}) {
    final isEditing = service != null;
    final titleCtrl = TextEditingController(text: service?.title ?? '');
    final descCtrl = TextEditingController(text: service?.description ?? '');
    final priceCtrl = TextEditingController(
        text: service != null ? '${service.price.toInt()}' : '999');
    int duration = service?.durationMinutes ?? 45;
    String category = service?.category ?? 'Mentorship';
    final List<TextEditingController> deliverableCtrls =
        (service?.deliverables ?? [
      'Live 1:1 consultation & screen share',
      'Follow-up summary notes and next steps',
    ])
            .map((d) => TextEditingController(text: d))
            .toList();

    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isEditing ? 'Edit Service' : 'Add New Service',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Title
                      const Text('Service Title',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: titleCtrl,
                        decoration: InputDecoration(
                          hintText: 'e.g. Flutter Architecture Review',
                          prefixIcon: const Icon(Icons.title_rounded,
                              size: 20, color: AppColors.muted),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Category & Duration
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Category',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  decoration: BoxDecoration(
                                    color: AppColors.field,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.line),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: category,
                                      isExpanded: true,
                                      items: [
                                        'Mentorship',
                                        'Technical',
                                        'Interview',
                                        'Career',
                                      ].map((c) {
                                        return DropdownMenuItem(
                                            value: c, child: Text(c));
                                      }).toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          setModalState(() => category = val);
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Duration',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  decoration: BoxDecoration(
                                    color: AppColors.field,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.line),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<int>(
                                      value: duration,
                                      isExpanded: true,
                                      items: [15, 30, 45, 60, 90].map((d) {
                                        return DropdownMenuItem(
                                            value: d, child: Text('$d mins'));
                                      }).toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          setModalState(() => duration = val);
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Price
                      const Text('Price (₹ INR)',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: '999',
                          prefixIcon: const Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            child: Text(
                              '₹',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Description
                      const Text('Description',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: descCtrl,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText:
                              'Describe what value this session will provide to learners...',
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Deliverables
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Key Deliverables',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700)),
                          TextButton.icon(
                            onPressed: () {
                              setModalState(() {
                                deliverableCtrls.add(TextEditingController());
                              });
                            },
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add Point'),
                            style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary),
                          ),
                        ],
                      ),
                      ...deliverableCtrls.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final ctrl = entry.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: ctrl,
                                  decoration: InputDecoration(
                                    hintText:
                                        'e.g. Code walkthrough & checklist',
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                  ),
                                ),
                              ),
                              if (deliverableCtrls.length > 1)
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline,
                                      color: Colors.redAccent, size: 20),
                                  onPressed: () {
                                    setModalState(() {
                                      deliverableCtrls.removeAt(idx);
                                    });
                                  },
                                ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 20),

                      // Save button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  if (titleCtrl.text.trim().isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                              Text('Please enter service title')),
                                    );
                                    return;
                                  }
                                  final parsedPrice =
                                      double.tryParse(priceCtrl.text) ?? 499.0;
                                  final deliverables = deliverableCtrls
                                      .map((c) => c.text.trim())
                                      .where((t) => t.isNotEmpty)
                                      .toList();

                                  final provider =
                                      context.read<ExpertServicesProvider>();
                                  final navigator = Navigator.of(ctx);
                                  final scaffoldMessenger =
                                      ScaffoldMessenger.of(context);

                                  setModalState(() => isSubmitting = true);
                                  bool success = false;
                                  try {
                                    if (isEditing) {
                                      final updated =
                                          service.toPackage().copyWith(
                                                title: titleCtrl.text.trim(),
                                                description:
                                                    descCtrl.text.trim(),
                                                price: parsedPrice,
                                                durationMinutes: duration,
                                                category: category,
                                                deliverables: deliverables,
                                              );
                                      success =
                                          await provider.updateService(updated);
                                    } else {
                                      final newPkg = ExpertServicePackage(
                                        id: '',
                                        title: titleCtrl.text.trim(),
                                        description: descCtrl.text.trim(),
                                        durationMinutes: duration,
                                        price: parsedPrice,
                                        category: category,
                                        isActive: true,
                                        deliverables: deliverables.isNotEmpty
                                            ? deliverables
                                            : [
                                                'Direct 1:1 session with expert'
                                              ],
                                      );
                                      success =
                                          await provider.addService(newPkg);
                                    }
                                  } catch (_) {
                                    success = false;
                                  }

                                  if (success) {
                                    navigator.pop();
                                    scaffoldMessenger.showSnackBar(
                                      SnackBar(
                                        content: Text(isEditing
                                            ? 'Service updated successfully'
                                            : 'New service published'),
                                        backgroundColor: AppColors.primary,
                                      ),
                                    );
                                  } else {
                                    setModalState(() => isSubmitting = false);
                                    final err = provider.errorMessage ??
                                        'Failed to save service';
                                    scaffoldMessenger.showSnackBar(
                                      SnackBar(
                                        content: Text(err),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                  }
                                },
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  isEditing ? 'Save Changes' : 'Publish Service',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDeleteService(ExpertServiceItem service) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Delete Service',
            style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text(
            'Are you sure you want to delete "${service.title}"? Learners will no longer be able to book this package.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              final navigator = Navigator.of(ctx);
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              final provider = context.read<ExpertServicesProvider>();
              navigator.pop();
              final success = await provider.deleteService(service.id);
              if (success) {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(content: Text('Service removed')),
                );
              } else {
                final err = provider.errorMessage ?? 'Failed to delete service';
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                      content: Text(err), backgroundColor: Colors.redAccent),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
