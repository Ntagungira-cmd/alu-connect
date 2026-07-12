import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/validators.dart';
import '../../../core/widgets/tag_input.dart';
import '../data/app_user.dart';
import '../data/auth_repository.dart';

/// Two-step onboarding: pick a role, then complete a profile. Founders finish
/// here with an empty startup slate and are prompted to register a startup
/// (which enters admin review) from their home.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _headline = TextEditingController();
  final _bio = TextEditingController();

  UserRole _role = UserRole.student;
  List<String> _skills = [];
  List<String> _links = [];
  bool _loading = false;
  int _step = 0;

  @override
  void dispose() {
    _pageController.dispose();
    _name.dispose();
    _headline.dispose();
    _bio.dispose();
    super.dispose();
  }

  void _goToProfile() {
    setState(() => _step = 1);
    _pageController.animateToPage(
      1,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _finish() async {
    if (!_formKey.currentState!.validate()) return;
    final existing = ref.read(currentUserProvider).value;
    if (existing == null) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).saveProfile(
            existing.copyWith(
              name: _name.text.trim(),
              role: _role,
              headline: _headline.text.trim(),
              bio: _bio.text.trim(),
              skills: _role == UserRole.student ? _skills : const [],
              portfolioLinks: _links,
              onboarded: true,
            ),
          );
      // Router redirects to /home once onboarded flips true.
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save profile: $e')),
        );
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_step == 0 ? 'Choose your role' : 'Set up your profile'),
        leading: _step == 1
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  setState(() => _step = 0);
                  _pageController.animateToPage(
                    0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                  );
                },
              )
            : null,
      ),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: [_roleStep(), _profileStep()],
      ),
    );
  }

  Widget _roleStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'How will you use ALU Connect?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            'You can focus on one role for now. Founders register a startup '
            'after onboarding for admin verification.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          _RoleCard(
            title: 'Student',
            subtitle:
                'Discover internships and apply to student-led startups.',
            icon: Icons.school_outlined,
            selected: _role == UserRole.student,
            onTap: () => setState(() => _role = UserRole.student),
          ),
          const SizedBox(height: 12),
          _RoleCard(
            title: 'Startup founder',
            subtitle: 'Post opportunities and recruit ALU talent.',
            icon: Icons.rocket_launch_outlined,
            selected: _role == UserRole.founder,
            onTap: () => setState(() => _role = UserRole.founder),
          ),
          const SizedBox(height: 32),
          FilledButton(onPressed: _goToProfile, child: const Text('Continue')),
        ],
      ),
    );
  }

  Widget _profileStep() {
    final isStudent = _role == UserRole.student;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => Validators.required(v, field: 'Name'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _headline,
              decoration: InputDecoration(
                labelText: 'Headline',
                hintText: isStudent
                    ? 'e.g. 2nd-year CS student, aspiring designer'
                    : 'e.g. Founder, building fintech for Africa',
                prefixIcon: const Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _bio,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'About you',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
            const SizedBox(height: 16),
            if (isStudent) ...[
              TagInput(
                label: 'Your skills',
                hint: 'Add a skill and press enter',
                values: _skills,
                suggestions: kSkillSuggestions,
                onChanged: (v) => setState(() => _skills = v),
              ),
              const SizedBox(height: 16),
            ],
            TagInput(
              label: isStudent ? 'Portfolio links' : 'Relevant links',
              hint: 'GitHub, Behance, LinkedIn, personal site...',
              values: _links,
              onChanged: (v) => setState(() => _links = v),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _loading ? null : _finish,
              child: _loading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Finish'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
          color: selected ? scheme.primaryContainer.withValues(alpha: 0.3) : null,
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: scheme.primaryContainer,
              child: Icon(icon, color: scheme.primary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (selected) Icon(Icons.check_circle, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}
