import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/validators.dart';
import '../../../core/widgets/async_value_widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../data/startup.dart';
import '../data/startup_repository.dart';

/// Create or edit a startup. Editing a rejected startup resubmits it for
/// review (status returns to pending), giving founders a clear path to fix
/// issues raised by the admin.
class StartupFormScreen extends ConsumerStatefulWidget {
  const StartupFormScreen({super.key, this.startupId});
  final String? startupId;

  bool get isEdit => startupId != null;

  @override
  ConsumerState<StartupFormScreen> createState() => _StartupFormScreenState();
}

class _StartupFormScreenState extends ConsumerState<StartupFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _tagline = TextEditingController();
  final _description = TextEditingController();
  final _sector = TextEditingController();
  final _website = TextEditingController();
  final _logo = TextEditingController();
  bool _hydrated = false;
  bool _loading = false;
  Startup? _existing;

  @override
  void dispose() {
    _name.dispose();
    _tagline.dispose();
    _description.dispose();
    _sector.dispose();
    _website.dispose();
    _logo.dispose();
    super.dispose();
  }

  void _hydrate(Startup s) {
    _existing = s;
    _name.text = s.name;
    _tagline.text = s.tagline;
    _description.text = s.description;
    _sector.text = s.sector;
    _website.text = s.website;
    _logo.text = s.logoUrl ?? '';
    _hydrated = true;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = ref.read(currentUserProvider).value?.uid;
    if (uid == null) return;
    setState(() => _loading = true);
    final repo = ref.read(startupRepositoryProvider);
    try {
      if (widget.isEdit && _existing != null) {
        await repo.update(
          _existing!.copyWith(
            name: _name.text.trim(),
            tagline: _tagline.text.trim(),
            description: _description.text.trim(),
            sector: _sector.text.trim(),
            website: _website.text.trim(),
            logoUrl: _logo.text.trim(),
            // Any edit re-enters the review queue.
            status: VerificationStatus.pending,
            rejectionReason: '',
          ),
        );
      } else {
        await repo.create(
          Startup(
            id: '',
            name: _name.text.trim(),
            founderId: uid,
            tagline: _tagline.text.trim(),
            description: _description.text.trim(),
            sector: _sector.text.trim(),
            website: _website.text.trim(),
            logoUrl: _logo.text.trim(),
            memberIds: [uid],
          ),
        );
      }
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Saved. Your startup is pending admin review.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEdit && !_hydrated) {
      final async = ref.watch(startupProvider(widget.startupId!));
      return Scaffold(
        appBar: AppBar(title: const Text('Edit startup')),
        body: async.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(message: '$e'),
          data: (s) {
            if (s == null) {
              return const EmptyView(title: 'Startup not found');
            }
            _hydrate(s);
            return _form(context);
          },
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.isEdit ? 'Edit startup' : 'Register startup')),
      body: _form(context),
    );
  }

  Widget _form(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Only genuine ALU student-led startups are approved. Give the '
            'reviewer enough detail to verify your venture.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Startup name'),
            validator: (v) => Validators.required(v, field: 'Name'),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _tagline,
            decoration: const InputDecoration(
              labelText: 'Tagline',
              hintText: 'One line on what you do',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _sector,
            decoration: const InputDecoration(
              labelText: 'Sector',
              hintText: 'Fintech, EdTech, Agritech...',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _description,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Description',
              alignLabelWithHint: true,
              hintText: 'What you are building, traction, team, ALU link...',
            ),
            validator: (v) => Validators.required(v, field: 'Description'),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _website,
            decoration: const InputDecoration(
              labelText: 'Website / social (optional)',
              prefixIcon: Icon(Icons.link),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _logo,
            decoration: const InputDecoration(
              labelText: 'Logo URL (optional)',
              prefixIcon: Icon(Icons.image_outlined),
            ),
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.isEdit
                    ? 'Save & resubmit for review'
                    : 'Submit for verification'),
          ),
        ],
      ),
    );
  }
}
