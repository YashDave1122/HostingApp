
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pre_dashboard/features/onboarding/provider/onboarding_provider.dart';
import 'package:pre_dashboard/shared/theme/app_colors.dart';
import 'package:pre_dashboard/shared/theme/app_text_styles.dart';

import '../widgets/experience_card.dart';
import 'onboarding_question_screen.dart';

class ExperienceSelectionScreen extends ConsumerStatefulWidget {
  const ExperienceSelectionScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<ExperienceSelectionScreen> createState() => _ExperienceSelectionScreenState();
}

class _ExperienceSelectionScreenState extends ConsumerState<ExperienceSelectionScreen> {
  DateTime? _lastTap;
  int? _lastTappedId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(onboardingProvider.notifier).loadExperiences();
    });
  }

  void _handleExperienceTap(int experienceId) {
    final now = DateTime.now();
    final isDoubleTap = _lastTappedId == experienceId &&
        _lastTap != null &&
        now.difference(_lastTap!).inMilliseconds < 300;

    final notifier = ref.read(onboardingProvider.notifier);

    if (isDoubleTap) {
      // Double-click: Deselect and return to original position
      notifier.toggleExperienceSelection(experienceId);
    } else {
      // Single click: Normal selection behavior
      notifier.toggleExperienceSelection(experienceId);
    }

    _lastTap = now;
    _lastTappedId = experienceId;
  }

  void _handleNextPressed() {
    final notifier = ref.read(onboardingProvider.notifier);
    final state = ref.read(onboardingProvider);

    notifier.logState();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const OnboardingQuestionScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var Width = MediaQuery.of(context).size.width;
    var Height = MediaQuery.of(context).size.height;
    final state = ref.watch(onboardingProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What kind of hotspots do you want to host?',
                style: AppTextStyles.darkHeadline,
              ),
               SizedBox(height:Height*0.02),

              if (state.isLoading)
                Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.darkAccent),
                  ),
                )
              else
                Expanded(
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                       SizedBox(width: Width*0.02),
                      ...state.experiences.asMap().entries.map((entry) {
                        final index = entry.key;
                        final experience = entry.value;
                        final isSelected = state.selectedExperienceIds.contains(experience.id);

                        return Row(
                          children: [
                            ExperienceCard(
                              experience: experience,
                              isSelected: isSelected,
                              onTap: () => _handleExperienceTap(experience.id),
                              shouldAnimate: true,
                            ),
                             SizedBox(width:Width*0.04),
                          ],
                        );
                      }).toList(),
                       SizedBox(width: Width*0.02),
                    ],
                  ),
                ),

              Text(
                '/ Describe your perfect hotspot',
                style: AppTextStyles.darkBodySmall,
              ),
               SizedBox(height:Height*0.02),
              _buildDarkTextField(state.description),
               SizedBox(height:Height*0.02),
              _buildDarkButton(state.selectedExperienceIds.length),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDarkTextField(String value) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.darkBorder),
      ),
      child: TextField(
        onChanged: (text) {
          ref.read(onboardingProvider.notifier).updateDescription(text);
        },
        controller: TextEditingController(text: value)
          ..selection = TextSelection.collapsed(offset: value.length),
        maxLines: 4,
        maxLength: 250,
        style: AppTextStyles.darkBodyLarge.copyWith(color: AppColors.darkTextPrimary),
        decoration: InputDecoration(
          hintText: 'Tell us about your ideal gathering...',
          hintStyle: AppTextStyles.darkBodySmall.copyWith(color: AppColors.darkTextSecondary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
          counterText: '',
          counterStyle: AppTextStyles.darkBodySmall,
        ),
      ),
    );
  }

  Widget _buildDarkButton(int selectedCount) {
    var Width = MediaQuery.of(context).size.width;
    var Height = MediaQuery.of(context).size.height;
    return SizedBox(
      width: double.infinity,
      // height:Height*0.02,
      child: ElevatedButton(
        onPressed: selectedCount > 0 ? _handleNextPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.darkAccent,
          foregroundColor: AppColors.darkTextPrimary,
          disabledBackgroundColor: AppColors.darkBorder,
          disabledForegroundColor: AppColors.darkTextSecondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: Text(
          'Next: +$selectedCount',
          style: AppTextStyles.darkButton,
        ),
      ),
    );
  }
}