import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants.dart';
import '../../../core/validators.dart';
import '../../../core/widgets/async_value_widgets.dart';
import '../../../core/widgets/tag_input.dart';
import '../../auth/data/app_user.dart';
import '../../auth/data/auth_repository.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _headline;
  late final TextEditingController _bio;
  late final TextEditingController _photo;
  late List<String> _skills;
  late List<String> _links;
  bool _init = false;
  bool _loading = false;

  @override
  void dispose() {
    if (_init) {
      _name.dispose();
      _headline.dispose();
      _bio.dispose();
      _photo.dispose();
    }
    super.dispose();
  }

  void _hydrate(AppUser u) {
    _name = TextEditingController(text: u.name);
    _headline = TextEditingController(text: u.headline);
    _bio = TextEditingController(text: u.bio);
    _photo = TextEditingController(text: u.photoUrl ?? '');
    _skills = [...u.skills];
    _links = [...u.portfolioLinks];
    _init = true;
  }

  Future<void> _save(AppUser current) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).saveProfile(
            current.copyWith(
              name: _name.text.trim(),
              headline: _headline.text.trim(),
              bio: _bio.text.trim(),
              skills: _skills,
              portfolioLinks: _links,
              photoUrl: _photo.text.trim(),
            ),
          );
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    if (user == null) {
      return const Scaffold(body: LoadingView());
    }
    if (!_init) _hydrate(user);
    final isStudent = user.role == UserRole.student;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (v) => Validators.required(v, field: 'Name'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _headline,
              decoration: const InputDecoration(labelText: 'Headline'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _bio,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'About',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _photo,
              decoration: const InputDecoration(
                labelText: 'Photo URL (optional)',
                prefixIcon: Icon(Icons.image_outlined),
              ),
            ),
            const SizedBox(height: 16),
            if (isStudent) ...[
              TagInput(
                label: 'Skills',
                values: _skills,
                suggestions: kSkillSuggestions,
                onChanged: (v) => setState(() => _skills = v),
              ),
              const SizedBox(height: 16),
            ],
            TagInput(
              label: 'Links',
              values: _links,
              onChanged: (v) => setState(() => _links = v),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _loading ? null : () => _save(user),
              child: _loading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}
