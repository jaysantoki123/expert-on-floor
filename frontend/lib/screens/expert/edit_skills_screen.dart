import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/expert_provider.dart';
import '../../repositories/expert_repository.dart';

class EditSkillsScreen extends StatefulWidget {
  const EditSkillsScreen({super.key});

  @override
  State<EditSkillsScreen> createState() => _EditSkillsScreenState();
}

class _EditSkillsScreenState extends State<EditSkillsScreen> {
  List<_SkillItem> _skills = [];
  bool _isLoading = true;
  bool _isSaving = false;

  // Predefined suggestion list for adding new skills
  final List<String> _availableSkills = [
    'Flutter Development',
    'Dart Programming',
    'Firebase',
    'Mobile App Architecture',
    'Git & Version Control',
    'UI/UX Design',
    'Node.js Development',
    'React Native',
    'Python Programming',
    'Swift (iOS)',
    'Kotlin (Android)',
    'SQL Databases',
    'AWS Cloud Architecture',
    'Docker & CI/CD',
    'System Design',
    'Project Management',
  ];

  final List<String> _levels = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'Expert',
  ];

  @override
  void initState() {
    super.initState();
    _loadSkills();
  }

  static _SkillType _inferSkillType(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('flutter')) return _SkillType.flutter;
    if (lower.contains('dart')) return _SkillType.dart;
    if (lower.contains('fire')) return _SkillType.firebase;
    if (lower.contains('architect') ||
        lower.contains('mobile') ||
        lower.contains('system')) {
      return _SkillType.architecture;
    }
    if (lower.contains('git') || lower.contains('hub') || lower.contains('ci')) {
      return _SkillType.git;
    }
    if (lower.contains('ui') ||
        lower.contains('ux') ||
        lower.contains('design') ||
        lower.contains('figma')) {
      return _SkillType.uiux;
    }
    return _SkillType.other;
  }

  Future<void> _loadSkills() async {
    setState(() => _isLoading = true);
    try {
      final backendSkills = await ExpertRepository().getSkills();
      if (backendSkills.isNotEmpty) {
        _skills = backendSkills.map((item) {
          final name = item['name']?.toString() ?? 'Skill';
          final level = item['level']?.toString() ?? 'Intermediate';
          return _SkillItem(
            name: name,
            level: level,
            type: _inferSkillType(name),
          );
        }).toList();
      } else {
        // Fallback default skills if expert has none configured yet
        _skills = [
          _SkillItem(
            name: 'Flutter Development',
            level: 'Expert',
            type: _SkillType.flutter,
          ),
          _SkillItem(
            name: 'Dart Programming',
            level: 'Expert',
            type: _SkillType.dart,
          ),
          _SkillItem(
            name: 'Firebase',
            level: 'Advanced',
            type: _SkillType.firebase,
          ),
        ];
      }
    } catch (_) {
      // Keep defaults on network error
      if (_skills.isEmpty) {
        _skills = [
          _SkillItem(
            name: 'Flutter Development',
            level: 'Expert',
            type: _SkillType.flutter,
          ),
          _SkillItem(
            name: 'Dart Programming',
            level: 'Expert',
            type: _SkillType.dart,
          ),
        ];
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveSkills() async {
    setState(() => _isSaving = true);
    try {
      final skillMaps = _skills
          .map((s) => {'name': s.name, 'level': s.level})
          .toList();

      await ExpertRepository().updateSkills(skillMaps);

      // Refresh expert list in provider so changes immediately reflect to learners
      if (mounted) {
        try {
          context.read<ExpertProvider>().fetchExperts(forceRefresh: true);
        } catch (_) {}
      }

      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Skills updated successfully! 🎉'),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update skills: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showAddSkillDialog() {
    final textController = TextEditingController();
    String selectedLevel = _levels[1]; // Default to Intermediate

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Add New Skill',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Skill Name',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: textController,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'e.g. Flutter, Node.js, Python...',
                        hintStyle: const TextStyle(fontSize: 13, color: AppColors.muted),
                        filled: true,
                        fillColor: AppColors.inkSoft,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Suggestions:',
                      style: TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _availableSkills.take(8).map((suggestion) {
                        final isSelected = textController.text == suggestion;
                        return InkWell(
                          onTap: () {
                            setDialogState(() {
                              textController.text = suggestion;
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.primarySoft : const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? AppColors.primary : AppColors.line,
                              ),
                            ),
                            child: Text(
                              suggestion,
                              style: TextStyle(
                                fontSize: 11,
                                color: isSelected ? AppColors.primary : AppColors.ink,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Proficiency Level',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.inkSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedLevel,
                          isExpanded: true,
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.muted,
                          ),
                          items: _levels.map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(
                                value,
                                style: const TextStyle(fontSize: 14),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() => selectedLevel = val);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final skillName = textController.text.trim();
                    if (skillName.isEmpty) return;

                    setState(() {
                      if (!_skills.any((s) => s.name.toLowerCase() == skillName.toLowerCase())) {
                        _skills.add(
                          _SkillItem(
                            name: skillName,
                            level: selectedLevel,
                            type: _inferSkillType(skillName),
                          ),
                        );
                      }
                    });
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Add',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Edit Skills',
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(AppColors.primary),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _skills.isEmpty ? null : _saveSkills,
              child: const Padding(
                padding: EdgeInsets.only(right: 8.0),
                child: Text(
                  'Save',
                  style: TextStyle(
                    color: Color(0xFF009D45),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: AppColors.line.withValues(alpha: 0.5),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : RefreshIndicator(
              onRefresh: _loadSkills,
              color: AppColors.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Banner Tip Card
                    _buildBoltBanner(),
                    const SizedBox(height: 24),

                    // Your Skills Title
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Your Skills',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          '${_skills.length} skills',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Reorderable list or empty state
                    if (_skills.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFBFA),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.psychology_outlined, size: 40, color: AppColors.muted),
                            SizedBox(height: 12),
                            Text(
                              'No skills added yet',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.ink,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Tap "Add New Skill" below to add your primary skills.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: AppColors.muted),
                            ),
                          ],
                        ),
                      )
                    else
                      Theme(
                        data: Theme.of(context).copyWith(
                          canvasColor: Colors.transparent,
                        ),
                        child: SizedBox(
                          height: _skills.length * 76.0,
                          child: ReorderableListView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _skills.length,
                            buildDefaultDragHandles: false,
                            // ignore: deprecated_member_use
                            onReorder: (int oldIndex, int newIndex) {
                              setState(() {
                                if (oldIndex < newIndex) {
                                  newIndex -= 1;
                                }
                                final _SkillItem item = _skills.removeAt(oldIndex);
                                _skills.insert(newIndex, item);
                              });
                            },
                            itemBuilder: (context, index) {
                              final skill = _skills[index];
                              return _buildSkillTile(skill, index);
                            },
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),

                    // Add Skill Button
                    GestureDetector(
                      onTap: _showAddSkillDialog,
                      child: CustomPaint(
                        painter: DashedBorderPainter(
                          color: const Color(0xFF22C55E),
                          radius: 12,
                          strokeWidth: 1,
                          dashPattern: const [6, 4],
                        ),
                        child: Container(
                          width: double.infinity,
                          height: 52,
                          alignment: Alignment.center,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                color: Color(0xFF22C55E),
                                size: 18,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Add New Skill',
                                style: TextStyle(
                                  color: Color(0xFF22C55E),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Skill Levels Legend Title
                    const Text(
                      'Skill Levels',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Legend rows
                    _buildLegendRow(
                      'Beginner',
                      const Color(0xFFEFF6FF),
                      const Color(0xFF3B82F6),
                      'Basic understanding of the skill',
                    ),
                    const SizedBox(height: 14),
                    _buildLegendRow(
                      'Intermediate',
                      const Color(0xFFFFF7ED),
                      const Color(0xFFD97706),
                      'Good practical knowledge',
                    ),
                    const SizedBox(height: 14),
                    _buildLegendRow(
                      'Advanced',
                      const Color(0xFFF3E8FF),
                      const Color(0xFFA855F7),
                      'Strong knowledge and some experience',
                    ),
                    const SizedBox(height: 14),
                    _buildLegendRow(
                      'Expert',
                      const Color(0xFFEAF7EF),
                      const Color(0xFF22C55E),
                      'Extensive experience and deep expertise',
                    ),

                    const SizedBox(height: 28),

                    // Bottom Tip Card
                    _buildBottomTipCard(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildBoltBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF7EF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFF22C55E),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.flash_on_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Showcase your expertise',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Add skills relevant to your expertise. These will help learners find you easily in search and explore your profile.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF4B5563),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillTile(_SkillItem skill, int index) {
    return Container(
      key: ValueKey(skill.name),
      height: 64,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.015),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Drag Grip Handle
          ReorderableDragStartListener(
            index: index,
            child: const Icon(
              Icons.drag_indicator_rounded,
              color: Color(0xFFD1D5DB),
              size: 20,
            ),
          ),
          const SizedBox(width: 14),

          // Skill logo
          _buildSkillLogo(skill.type),
          const SizedBox(width: 14),

          // Skill Name
          Expanded(
            child: Text(
              skill.name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Outlined Level Dropdown Button
          PopupMenuButton<String>(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (String level) {
              setState(() {
                skill.level = level;
              });
            },
            itemBuilder: (BuildContext context) {
              return _levels.map((String level) {
                return PopupMenuItem<String>(
                  value: level,
                  child: Text(
                    level,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: level == skill.level
                          ? AppColors.primary
                          : AppColors.ink,
                    ),
                  ),
                );
              }).toList();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    skill.level,
                    style: const TextStyle(
                      color: Color(0xFF22C55E),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFF22C55E),
                    size: 14,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Delete icon
          GestureDetector(
            onTap: () {
              setState(() {
                _skills.removeAt(index);
              });
            },
            child: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFEF4444),
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillLogo(_SkillType type) {
    switch (type) {
      case _SkillType.flutter:
        return const SizedBox(
          width: 32,
          height: 32,
          child: Center(child: FlutterLogo(size: 22)),
        );
      case _SkillType.dart:
        return Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          child: Transform.rotate(
            angle: 0.785, // 45 degrees
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF00B4DB), Color(0xFF0083B0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(3),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00B4DB).withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(1, 1),
                  ),
                ],
              ),
            ),
          ),
        );
      case _SkillType.firebase:
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFFFFF7ED),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.local_fire_department_rounded,
            color: Color(0xFFF59E0B),
            size: 20,
          ),
        );
      case _SkillType.architecture:
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFFEAF7EF),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.phonelink_setup_rounded,
            color: Color(0xFF22C55E),
            size: 18,
          ),
        );
      case _SkillType.git:
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFFFEF2F2),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.commit_rounded,
            color: Color(0xFFEF4444),
            size: 20,
          ),
        );
      case _SkillType.uiux:
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFFF5F3FF),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.architecture_rounded,
            color: Color(0xFF8B5CF6),
            size: 18,
          ),
        );
      case _SkillType.other:
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFFF3F4F6),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.code_rounded,
            color: Color(0xFF6B7280),
            size: 18,
          ),
        );
    }
  }

  Widget _buildLegendRow(String title, Color bg, Color textCol, String desc) {
    return Row(
      children: [
        Container(
          width: 90,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            title,
            style: TextStyle(
              color: textCol,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            desc,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF4B5563),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomTipCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.8),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF7EF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              color: Color(0xFF22C55E),
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tip',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: Color(0xFF22C55E),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Keep your skills up to date to attract more learners.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF6B7280),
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
}

enum _SkillType { flutter, dart, firebase, architecture, git, uiux, other }

class _SkillItem {
  final String name;
  String level;
  final _SkillType type;

  _SkillItem({required this.name, required this.level, required this.type});
}

// Custom Painter to draw dashed borders for the "Add New Skill" button
class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double strokeWidth;
  final List<int> dashPattern;

  DashedBorderPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
    required this.dashPattern,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );

    final Path path = Path()..addRRect(rrect);
    final Path dashedPath = _buildDashedPath(path, dashPattern);

    canvas.drawPath(dashedPath, paint);
  }

  Path _buildDashedPath(Path source, List<int> pattern) {
    final Path dest = Path();
    for (final PathMetric metric in source.computeMetrics()) {
      double distance = 0.0;
      bool draw = true;
      int index = 0;

      while (distance < metric.length) {
        final double len = pattern[index].toDouble();
        if (draw) {
          dest.addPath(
            metric.extractPath(
              distance,
              (distance + len).clamp(0.0, metric.length),
            ),
            Offset.zero,
          );
        }
        distance += len;
        draw = !draw;
        index = (index + 1) % pattern.length;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
