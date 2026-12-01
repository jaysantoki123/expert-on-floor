import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/expert_availability_provider.dart';

class ExpertAvailabilityScreen extends StatefulWidget {
  const ExpertAvailabilityScreen({super.key});

  @override
  State<ExpertAvailabilityScreen> createState() =>
      _ExpertAvailabilityScreenState();
}

class _ExpertAvailabilityScreenState extends State<ExpertAvailabilityScreen> {
  final Color primaryGreen = const Color(0xFF0F8C43);
  final Color bgLight = const Color(0xFFFAFBFA);

  DateTime _currentDate = DateTime(DateTime.now().year, DateTime.now().month, 1);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ExpertAvailabilityProvider>().loadAvailability();
      }
    });
  }

  void _previousMonth() {
    setState(() {
      _currentDate = DateTime(_currentDate.year, _currentDate.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentDate = DateTime(_currentDate.year, _currentDate.month + 1, 1);
    });
  }

  String _getMonthName(int month) {
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return monthNames[month - 1];
  }

  TimeOfDay _parseTimeOfDay(String hhmm, TimeOfDay fallback) {
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return fallback;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return fallback;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<TimeOfDay?> _pickTime(TimeOfDay initial, {Color? accentColor}) {
    return showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: accentColor ?? primaryGreen,
              onPrimary: Colors.white,
              onSurface: AppColors.ink,
            ),
          ),
          child: child!,
        );
      },
    );
  }

  Future<void> _showEditDayScheduleSheet(String dayKey) async {
    final provider = context.read<ExpertAvailabilityProvider>();
    final fullLabel =
        ExpertAvailabilityProvider.weekdayFullLabels[dayKey] ?? dayKey;
    final existingRanges = provider.weeklySchedule[dayKey] ?? const [];

    bool isAvailable = existingRanges.isNotEmpty;
    final List<Map<String, TimeOfDay>> shifts = existingRanges.isNotEmpty
        ? existingRanges.map((r) {
            final parts = r.split('-');
            return {
              'start': _parseTimeOfDay(
                parts.isNotEmpty ? parts[0] : '09:00',
                const TimeOfDay(hour: 9, minute: 0),
              ),
              'end': _parseTimeOfDay(
                parts.length > 1 ? parts[1] : '17:00',
                const TimeOfDay(hour: 17, minute: 0),
              ),
            };
          }).toList()
        : [
            {
              'start': const TimeOfDay(hour: 9, minute: 0),
              'end': const TimeOfDay(hour: 17, minute: 0),
            }
          ];

    String? validationError;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                24 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$fullLabel Availability',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            isAvailable ? 'Available' : 'Day Off',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isAvailable ? primaryGreen : AppColors.muted,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Switch(
                            value: isAvailable,
                            activeThumbColor: primaryGreen,
                            onChanged: (val) {
                              setModalState(() {
                                isAvailable = val;
                                validationError = null;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (!isAvailable)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: bgLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Text(
                        'Learners will not be able to book sessions on this day.',
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                    )
                  else ...[
                    ...List.generate(shifts.length, (idx) {
                      final shift = shifts[idx];
                      final start = shift['start']!;
                      final end = shift['end']!;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: bgLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _TimeChipButton(
                                label: 'From',
                                timeText: start.format(context),
                                onTap: () async {
                                  final picked = await _pickTime(start);
                                  if (picked != null) {
                                    setModalState(() {
                                      shifts[idx]['start'] = picked;
                                      validationError = null;
                                    });
                                  }
                                },
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: AppColors.muted,
                              ),
                            ),
                            Expanded(
                              child: _TimeChipButton(
                                label: 'To',
                                timeText: end.format(context),
                                onTap: () async {
                                  final picked = await _pickTime(end);
                                  if (picked != null) {
                                    setModalState(() {
                                      shifts[idx]['end'] = picked;
                                      validationError = null;
                                    });
                                  }
                                },
                              ),
                            ),
                            if (shifts.length > 1)
                              IconButton(
                                onPressed: () {
                                  setModalState(() {
                                    shifts.removeAt(idx);
                                    validationError = null;
                                  });
                                },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                  size: 20,
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                    TextButton.icon(
                      onPressed: () {
                        setModalState(() {
                          shifts.add({
                            'start': const TimeOfDay(hour: 14, minute: 0),
                            'end': const TimeOfDay(hour: 18, minute: 0),
                          });
                        });
                      },
                      icon: Icon(Icons.add_circle_outline,
                          color: primaryGreen, size: 18),
                      label: Text(
                        'Add Another Time Slot',
                        style: TextStyle(
                          color: primaryGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  if (validationError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      validationError!,
                      style: const TextStyle(color: Colors.red, fontSize: 12.5),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        if (!isAvailable) {
                          provider.updateDaySchedule(dayKey, []);
                          Navigator.pop(sheetCtx);
                          return;
                        }

                        final List<String> formattedRanges = [];
                        for (final s in shifts) {
                          final start = s['start']!;
                          final end = s['end']!;
                          if (_toMinutes(start) >= _toMinutes(end)) {
                            setModalState(() {
                              validationError =
                                  'End time must be after start time for all slots.';
                            });
                            return;
                          }
                          final startStr =
                              ExpertAvailabilityProvider.formatTimeOfDay24(
                            start.hour,
                            start.minute,
                          );
                          final endStr =
                              ExpertAvailabilityProvider.formatTimeOfDay24(
                            end.hour,
                            end.minute,
                          );
                          formattedRanges.add('$startStr-$endStr');
                        }
                        provider.updateDaySchedule(dayKey, formattedRanges);
                        Navigator.pop(sheetCtx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Apply Schedule',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showBulkEditDialog() async {
    final provider = context.read<ExpertAvailabilityProvider>();
    final Set<String> selectedDays = {
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
    };
    bool markAvailable = true;
    TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 17, minute: 0);
    String? validationError;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                24 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  const Text(
                    'Bulk Edit Weekly Hours',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Select days to apply the same schedule at once.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        label: const Text('Weekdays'),
                        onPressed: () {
                          setModalState(() {
                            selectedDays
                              ..clear()
                              ..addAll([
                                'monday',
                                'tuesday',
                                'wednesday',
                                'thursday',
                                'friday',
                              ]);
                          });
                        },
                      ),
                      ActionChip(
                        label: const Text('Weekends'),
                        onPressed: () {
                          setModalState(() {
                            selectedDays
                              ..clear()
                              ..addAll(['saturday', 'sunday']);
                          });
                        },
                      ),
                      ActionChip(
                        label: const Text('All Days'),
                        onPressed: () {
                          setModalState(() {
                            selectedDays
                              ..clear()
                              ..addAll(ExpertAvailabilityProvider.weekdayKeys);
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ExpertAvailabilityProvider.weekdayKeys.map((day) {
                      final isSel = selectedDays.contains(day);
                      final label =
                          ExpertAvailabilityProvider.weekdayShortLabels[day] ??
                              day;
                      return FilterChip(
                        selected: isSel,
                        label: Text(label),
                        selectedColor: const Color(0xFFE2F3E9),
                        checkmarkColor: primaryGreen,
                        labelStyle: TextStyle(
                          color: isSel ? primaryGreen : AppColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (val) {
                          setModalState(() {
                            if (val) {
                              selectedDays.add(day);
                            } else {
                              selectedDays.remove(day);
                            }
                            validationError = null;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Set Selected Days As',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            markAvailable ? 'Available' : 'Day Off',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color:
                                  markAvailable ? primaryGreen : AppColors.muted,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Switch(
                            value: markAvailable,
                            activeThumbColor: primaryGreen,
                            onChanged: (val) {
                              setModalState(() {
                                markAvailable = val;
                                validationError = null;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (markAvailable) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _TimeChipButton(
                            label: 'Start Time',
                            timeText: startTime.format(context),
                            onTap: () async {
                              final picked = await _pickTime(startTime);
                              if (picked != null) {
                                setModalState(() {
                                  startTime = picked;
                                  validationError = null;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TimeChipButton(
                            label: 'End Time',
                            timeText: endTime.format(context),
                            onTap: () async {
                              final picked = await _pickTime(endTime);
                              if (picked != null) {
                                setModalState(() {
                                  endTime = picked;
                                  validationError = null;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (validationError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      validationError!,
                      style: const TextStyle(color: Colors.red, fontSize: 12.5),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        if (selectedDays.isEmpty) {
                          setModalState(() {
                            validationError = 'Select at least one day.';
                          });
                          return;
                        }
                        if (!markAvailable) {
                          provider.bulkUpdateSchedule(
                              selectedDays.toList(), []);
                          Navigator.pop(sheetCtx);
                          return;
                        }
                        if (_toMinutes(startTime) >= _toMinutes(endTime)) {
                          setModalState(() {
                            validationError =
                                'End time must be after start time.';
                          });
                          return;
                        }
                        final range =
                            '${ExpertAvailabilityProvider.formatTimeOfDay24(startTime.hour, startTime.minute)}-'
                            '${ExpertAvailabilityProvider.formatTimeOfDay24(endTime.hour, endTime.minute)}';
                        provider.bulkUpdateSchedule(
                            selectedDays.toList(), [range]);
                        Navigator.pop(sheetCtx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Apply to Selected Days',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showAddAvailabilityDialog({DateTime? initialDate}) async {
    DateTime? pickedDate = initialDate;
    pickedDate ??= await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryGreen,
              onPrimary: Colors.white,
              onSurface: AppColors.ink,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate == null || !mounted) return;

    final startPicked = await _pickTime(const TimeOfDay(hour: 10, minute: 0));
    if (startPicked == null || !mounted) return;

    final defaultEndHour = (startPicked.hour + 2).clamp(0, 23);
    final endPicked = await _pickTime(
      TimeOfDay(hour: defaultEndHour, minute: startPicked.minute),
    );
    if (endPicked == null || !mounted) return;

    if (_toMinutes(startPicked) >= _toMinutes(endPicked)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End time must be after start time.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final range =
        '${ExpertAvailabilityProvider.formatTimeOfDay24(startPicked.hour, startPicked.minute)}-'
        '${ExpertAvailabilityProvider.formatTimeOfDay24(endPicked.hour, endPicked.minute)}';
    final provider = context.read<ExpertAvailabilityProvider>();
    final existing = provider.dateOverrides[
            ExpertAvailabilityProvider.formatDateKey(pickedDate)] ??
        const [];
    final updatedRanges = List<String>.from(existing)..add(range);
    provider.setDateOverride(pickedDate, updatedRanges);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added custom availability on ${pickedDate.day}/${pickedDate.month}/${pickedDate.year} (${startPicked.format(context)} - ${endPicked.format(context)}). Tap Save Availability to publish.',
        ),
        backgroundColor: primaryGreen,
      ),
    );
  }

  Future<void> _showBlockDateDialog() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFD32F2F),
              onPrimary: Colors.white,
              onSurface: AppColors.ink,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate == null || !mounted) return;

    final provider = context.read<ExpertAvailabilityProvider>();
    final success = await provider.blockDate(pickedDate);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Blocked date: ${pickedDate.day}/${pickedDate.month}/${pickedDate.year}'
                : (provider.errorMessage ?? 'Failed to block date'),
          ),
          backgroundColor: success ? const Color(0xFFD32F2F) : Colors.red,
        ),
      );
    }
  }

  Future<void> _showDateDetailSheet(DateTime date) async {
    final provider = context.read<ExpertAvailabilityProvider>();
    final dateKey = ExpertAvailabilityProvider.formatDateKey(date);
    final isBlocked = provider.isDateBlocked(date);
    final hasOverride = provider.hasDateOverride(date);
    final booked = provider.getBookedSlotsForDate(date);
    final effective = provider.getEffectiveRangesForDate(date);

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
                'Schedule for $dateKey',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              if (isBlocked)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEAEA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'This date is currently blocked. Learners cannot book slots.',
                    style: TextStyle(
                      color: Color(0xFFD32F2F),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                )
              else if (effective.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: bgLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: const Text(
                    'Off / No availability configured for this date.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2F3E9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${hasOverride ? "Custom Override" : "Weekly Schedule"}: '
                    '${effective.map(ExpertAvailabilityProvider.formatRangeForDisplay).join(", ")}',
                    style: TextStyle(
                      color: primaryGreen,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              if (booked.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Active Booked Slots: ${booked.join(", ")}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        _showAddAvailabilityDialog(initialDate: date);
                      },
                      icon: Icon(Icons.edit_calendar_outlined,
                          color: primaryGreen, size: 18),
                      label: Text(
                        'Custom Hours',
                        style: TextStyle(
                          color: primaryGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.pop(sheetCtx);
                        final ok = isBlocked
                            ? await provider.unblockDate(date)
                            : await provider.blockDate(date);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? (isBlocked
                                        ? 'Unblocked $dateKey'
                                        : 'Blocked $dateKey')
                                    : (provider.errorMessage ??
                                        'Action failed'),
                              ),
                              backgroundColor: ok
                                  ? (isBlocked
                                      ? primaryGreen
                                      : const Color(0xFFD32F2F))
                                  : Colors.red,
                            ),
                          );
                        }
                      },
                      icon: Icon(
                        isBlocked ? Icons.check_circle_outline : Icons.block,
                        color: Colors.white,
                        size: 18,
                      ),
                      label: Text(
                        isBlocked ? 'Unblock Date' : 'Block Date',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isBlocked
                            ? primaryGreen
                            : const Color(0xFFD32F2F),
                      ),
                    ),
                  ),
                ],
              ),
              if (hasOverride) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () {
                      provider.clearDateOverride(date);
                      Navigator.pop(sheetCtx);
                    },
                    child: const Text(
                      'Reset to Weekly Default',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpertAvailabilityProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, 'Availability', 'Manage your calendar and slots'),
            if (provider.errorMessage != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEAEA),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline,
                        color: Color(0xFFD32F2F), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        provider.errorMessage!,
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFFD32F2F)),
                      ),
                    ),
                    TextButton(
                      onPressed: () => provider.loadAvailability(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: provider.isLoading
                  ? Center(
                      child: CircularProgressIndicator(color: primaryGreen),
                    )
                  : RefreshIndicator(
                      color: primaryGreen,
                      onRefresh: () => provider.loadAvailability(),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildVacationModeCard(provider),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Weekly Schedule',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.ink,
                                  ),
                                ),
                                InkWell(
                                  onTap: _showBulkEditDialog,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    child: Row(
                                      children: [
                                        Icon(Icons.settings,
                                            color: primaryGreen, size: 14),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Bulk Edit',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: primaryGreen,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _buildWeeklyScheduleCard(provider),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Specific Dates',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.ink,
                                  ),
                                ),
                                Text(
                                  'Tap a date to edit',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _buildCalendarCard(provider),
                            if (provider.blockedDateKeys.isNotEmpty ||
                                provider.dateOverrides.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              _buildExceptionsSummary(provider),
                            ],
                            const SizedBox(height: 24),
                            _buildActionButtons(provider),
                            const SizedBox(height: 24),
                            _buildInfoBox(),
                            const SizedBox(height: 80),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddAvailabilityDialog(),
        backgroundColor: primaryGreen,
        elevation: 2,
        tooltip: 'Add custom date slots',
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildVacationModeCard(ExpertAvailabilityProvider provider) {
    final isVacation = provider.vacationMode;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isVacation ? const Color(0xFFFFF8E1) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isVacation
              ? Colors.orange.withValues(alpha: 0.5)
              : AppColors.line.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isVacation
                  ? Colors.orange.withValues(alpha: 0.15)
                  : const Color(0xFFE2F3E9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.beach_access,
              color: isVacation ? Colors.orange[800] : primaryGreen,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isVacation ? 'Vacation Mode (Active)' : 'Vacation Mode',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isVacation
                      ? 'Your profile is temporarily hidden from new bookings'
                      : 'Temporarily hide your profile from search',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: isVacation,
            activeThumbColor: Colors.orange[800],
            onChanged: (val) async {
              final ok = await provider.setVacationMode(val);
              if (!ok && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      provider.errorMessage ?? 'Failed to toggle vacation mode',
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyScheduleCard(ExpertAvailabilityProvider provider) {
    final days = ExpertAvailabilityProvider.weekdayKeys;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: List.generate(days.length, (index) {
          final dayKey = days[index];
          final shortName =
              ExpertAvailabilityProvider.weekdayShortLabels[dayKey] ?? dayKey;
          final displayTime = provider.formatDayDisplay(dayKey);
          return _buildScheduleRow(
            dayKey,
            shortName,
            displayTime,
            isOdd: index.isOdd,
            isFirst: index == 0,
            isLast: index == days.length - 1,
          );
        }),
      ),
    );
  }

  Widget _buildScheduleRow(
    String dayKey,
    String dayLabel,
    String time, {
    required bool isOdd,
    bool isFirst = false,
    bool isLast = false,
  }) {
    final isOff = time == 'Off';
    return InkWell(
      onTap: () => _showEditDayScheduleSheet(dayKey),
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(12) : Radius.zero,
        bottom: isLast ? const Radius.circular(12) : Radius.zero,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: isOdd ? bgLight : Colors.white,
          borderRadius: BorderRadius.vertical(
            top: isFirst ? const Radius.circular(12) : Radius.zero,
            bottom: isLast ? const Radius.circular(12) : Radius.zero,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 42,
              child: Text(
                dayLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink.withValues(alpha: 0.85),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                time,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isOff ? FontWeight.normal : FontWeight.w500,
                  color: isOff ? AppColors.muted : AppColors.ink,
                ),
              ),
            ),
            Icon(
              Icons.edit_outlined,
              size: 16,
              color: isOff ? AppColors.muted : primaryGreen,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarCard(ExpertAvailabilityProvider provider) {
    final daysOfWeek = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    final firstDayOfMonth = DateTime(_currentDate.year, _currentDate.month, 1);
    final daysInCurrentMonth =
        DateTime(_currentDate.year, _currentDate.month + 1, 0).day;
    final firstWeekday = firstDayOfMonth.weekday; // 1 (Mon) to 7 (Sun)
    final daysInPreviousMonth =
        DateTime(_currentDate.year, _currentDate.month, 0).day;

    final List<Map<String, dynamic>> calendarDates = [];

    final int prevMonthDaysToFill = firstWeekday - 1;
    for (int i = prevMonthDaysToFill - 1; i >= 0; i--) {
      calendarDates.add({
        'day': '${daysInPreviousMonth - i}',
        'isCurrentMonth': false,
        'date': DateTime(
          _currentDate.year,
          _currentDate.month - 1,
          daysInPreviousMonth - i,
        ),
      });
    }

    for (int i = 1; i <= daysInCurrentMonth; i++) {
      final date = DateTime(_currentDate.year, _currentDate.month, i);
      String? highlight;

      if (provider.isDateBlocked(date)) {
        highlight = 'red';
      } else if (provider.hasDateOverride(date)) {
        highlight = 'green';
      } else if (provider.isRecurringAvailableDate(date)) {
        highlight = 'weekly';
      }

      calendarDates.add({
        'day': '$i',
        'isCurrentMonth': true,
        'date': date,
        'highlight': highlight,
        'hasBooking': provider.hasBookedSlots(date),
      });
    }

    final remainingDays =
        (calendarDates.length > 35 ? 42 : 35) - calendarDates.length;
    for (int i = 1; i <= remainingDays; i++) {
      calendarDates.add({
        'day': '$i',
        'isCurrentMonth': false,
        'date': DateTime(_currentDate.year, _currentDate.month + 1, i),
      });
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_getMonthName(_currentDate.month)} ${_currentDate.year}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: _previousMonth,
                    child: const Padding(
                      padding: EdgeInsets.all(4.0),
                      child: Icon(Icons.chevron_left,
                          color: AppColors.muted, size: 22),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _nextMonth,
                    child: const Padding(
                      padding: EdgeInsets.all(4.0),
                      child: Icon(Icons.chevron_right,
                          color: AppColors.muted, size: 22),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: daysOfWeek
                .map(
                  (day) => SizedBox(
                    width: 24,
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: calendarDates.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              final data = calendarDates[index];
              final isCurrentMonth = data['isCurrentMonth'] as bool;
              final day = data['day'] as String;
              final date = data['date'] as DateTime;
              final highlight = data['highlight'] as String?;
              final hasBooking = (data['hasBooking'] as bool?) ?? false;

              Color bgColor = Colors.transparent;
              Color textColor = isCurrentMonth
                  ? AppColors.ink
                  : AppColors.muted.withValues(alpha: 0.45);

              if (highlight == 'green') {
                bgColor = const Color(0xFFE2F3E9);
                textColor = primaryGreen;
              } else if (highlight == 'red') {
                bgColor = const Color(0xFFFFEAEA);
                textColor = const Color(0xFFD32F2F);
              } else if (highlight == 'weekly') {
                bgColor = const Color(0xFFF3F9F5);
                textColor = primaryGreen.withValues(alpha: 0.9);
              }

              return GestureDetector(
                onTap: isCurrentMonth ? () => _showDateDetailSheet(date) : null,
                child: Container(
                  decoration: BoxDecoration(
                    color: bgColor,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        day,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: (highlight == 'green' ||
                                  highlight == 'red')
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: textColor,
                        ),
                      ),
                      if (hasBooking)
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: primaryGreen,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _legendItem(const Color(0xFFE2F3E9), primaryGreen, 'Custom Slots'),
              _legendItem(
                  const Color(0xFFFFEAEA), const Color(0xFFD32F2F), 'Blocked'),
              _legendItem(const Color(0xFFF3F9F5), primaryGreen, 'Weekly'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendItem(Color bg, Color text, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: text.withValues(alpha: 0.4)),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      ],
    );
  }

  Widget _buildExceptionsSummary(ExpertAvailabilityProvider provider) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ...provider.blockedDateKeys.map(
          (dateKey) => Chip(
            backgroundColor: const Color(0xFFFFEAEA),
            side: BorderSide.none,
            label: Text(
              'Blocked: $dateKey',
              style: const TextStyle(
                color: Color(0xFFD32F2F),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            deleteIcon: const Icon(Icons.close, size: 15, color: Color(0xFFD32F2F)),
            onDeleted: () {
              final d = DateTime.tryParse(dateKey);
              if (d != null) provider.unblockDate(d);
            },
          ),
        ),
        ...provider.dateOverrides.entries.map(
          (entry) => Chip(
            backgroundColor: const Color(0xFFE2F3E9),
            side: BorderSide.none,
            label: Text(
              '${entry.key}: ${entry.value.map(ExpertAvailabilityProvider.formatRangeForDisplay).join(", ")}',
              style: TextStyle(
                color: primaryGreen,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            deleteIcon: Icon(Icons.close, size: 15, color: primaryGreen),
            onDeleted: () {
              final d = DateTime.tryParse(entry.key);
              if (d != null) provider.clearDateOverride(d);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(ExpertAvailabilityProvider provider) {
    final isSaving = provider.isSaving;

    return Column(
      children: [
        if (provider.hasUnsavedChanges)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.info_outline, size: 14, color: Colors.orange[800]),
                const SizedBox(width: 6),
                Text(
                  'You have unsaved schedule changes',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.orange[800],
                  ),
                ),
              ],
            ),
          ),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: isSaving
                ? null
                : () async {
                    final success = await provider.saveAvailability();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? 'Availability saved successfully!'
                                : (provider.errorMessage ??
                                    'Failed to save availability.'),
                          ),
                          backgroundColor: success ? primaryGreen : Colors.red,
                        ),
                      );
                    }
                  },
            icon: isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.check, color: Colors.white, size: 20),
            label: Text(
              isSaving ? 'Saving...' : 'Save Availability',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            onPressed: _showBlockDateDialog,
            icon: const Icon(Icons.block, color: Color(0xFFD32F2F), size: 20),
            label: const Text(
              'Block Dates',
              style: TextStyle(
                color: Color(0xFFD32F2F),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: BorderSide(
                color: AppColors.line.withValues(alpha: 0.5),
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoBox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F9F4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: primaryGreen, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Changes to your weekly schedule will apply to all future weeks unless specific date overrides or blocked dates are set.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.ink.withValues(alpha: 0.8),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String title, String subtitle) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppColors.ink,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    letterSpacing: -0.4,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeChipButton extends StatelessWidget {
  final String label;
  final String timeText;
  final VoidCallback onTap;

  const _TimeChipButton({
    required this.label,
    required this.timeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  timeText,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const Icon(Icons.access_time, size: 15, color: AppColors.muted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
