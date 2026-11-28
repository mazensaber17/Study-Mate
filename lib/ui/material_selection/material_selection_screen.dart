import 'package:flutter/material.dart';

import '../../repository/auth_repository.dart';
import '../../utils/app_colors.dart';
import '../app_routes.dart';
import '../onboarding/models/study_material.dart';
import '../onboarding/widgets/material_selection_slide.dart';

/// Course selection shown once a signed-in student profile has been created.
class MaterialSelectionScreen extends StatefulWidget {
  const MaterialSelectionScreen({super.key});

  @override
  State<MaterialSelectionScreen> createState() =>
      _MaterialSelectionScreenState();
}

class _MaterialSelectionScreenState extends State<MaterialSelectionScreen> {
  final AuthRepository _authRepository = AuthRepository();

  Future<void> _saveCourses(List<StudyMaterial> selected) async {
    try {
      await _authRepository.updateCourses(
        // `profiles.courses_id` is a bigint column in Supabase, so send the
        // numeric material IDs rather than display codes such as "DSP101".
        coursesId: selected.map((course) => course.id).toList(),
        courses: selected.map((course) => course.name).toList(),
      );
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save courses: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      body: SafeArea(
        child: MaterialSelectionSlide(
          isActive: true,
          onContinue: _saveCourses,
        ),
      ),
    );
  }
}
