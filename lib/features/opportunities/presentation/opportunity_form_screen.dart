import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants.dart';
import '../../../core/validators.dart';
import '../../../core/widgets/async_value_widgets.dart';
import '../../../core/widgets/tag_input.dart';
import '../../startups/data/startup.dart';
import '../../startups/data/startup_repository.dart';
import '../data/opportunity.dart';
import '../data/opportunity_repository.dart';

/// How long we wait on a Firestore read/write before treating it as a
/// connectivity failure. `cloud_firestore` futures for online-only
/// operations (e.g. a `.add()` that must be acknowledged by the backend, or a
/// stream's first snapshot on a doc that isn't cached yet) never complete
/// while the device can't reach the backend, so an explicit timeout is the
/// only way to avoid an indefinite spinner.
const _networkTimeout = Duration(seconds: 15);

/// Create or edit an opportunity. Startup identity fields are denormalised onto
/// the opportunity at write time so the discovery feed needs no extra reads.
class OpportunityFormScreen extends ConsumerStatefulWidget {
  const OpportunityFormScreen({
    super.key,
    required this.startupId,
    this.opportunityId,
    this.startup,
  });

  final String startupId;
  final String? opportunityId;

  /// Already-loaded startup, passed from the founder home screen so creating
  /// a role doesn't need a second network round trip just to re-fetch data
  /// the caller already had. Falls back to fetching by [startupId] if null
  /// (e.g. a deep link straight to this screen).
  final Startup? startup;

  bool get isEdit => opportunityId != null;

  @override
  ConsumerState<OpportunityFormScreen> createState() =>
      _OpportunityFormScreenState();
}

class _OpportunityFormScreenState
    extends ConsumerState<OpportunityFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController(text: 'Remote');
  OpportunityCategory _category = OpportunityCategory.softwareDevelopment;
  Commitment _commitment = Commitment.partTime;
  List<String> _skills = [];
  bool _hydrated = false;
  bool _loading = false;
  Opportunity? _existing;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    super.dispose();
  }

  void _hydrate(Opportunity o) {
    _existing = o;
    _title.text = o.title;
    _description.text = o.description;
    _location.text = o.location;
    _category = o.category;
    _commitment = o.commitment;
    _skills = [...o.skills];
    _hydrated = true;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final repo = ref.read(opportunityRepositoryProvider);
    try {
      if (widget.isEdit && _existing != null) {
        await repo
            .update(
              _existing!.copyWith(
                title: _title.text.trim(),
                description: _description.text.trim(),
                location: _location.text.trim(),
                category: _category,
                commitment: _commitment,
                skills: _skills,
              ),
            )
            .timeout(_networkTimeout);
      } else {
        final startup = widget.startup ??
            await ref
                .read(startupRepositoryProvider)
                .fetch(widget.startupId)
                .timeout(_networkTimeout);
        if (startup == null) throw Exception('Startup not found');
        await repo
            .create(
              Opportunity(
                id: '',
                startupId: startup.id,
                startupName: startup.name,
                startupVerified: startup.isVerified,
                startupLogoUrl: startup.logoUrl,
                title: _title.text.trim(),
                category: _category,
                description: _description.text.trim(),
                skills: _skills,
                commitment: _commitment,
                location: _location.text.trim(),
              ),
            )
            .timeout(_networkTimeout);
      }
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Opportunity saved')),
        );
      }
    } on TimeoutException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Couldn't reach the server. Check your connection and try again.",
            ),
          ),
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
      return Scaffold(
        appBar: AppBar(title: const Text('Edit role')),
        body: ref.watch(opportunityProvider(widget.opportunityId!)).when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(message: '$e'),
              data: (o) {
                if (o == null) {
                  return const EmptyView(title: 'Not found');
                }
                _hydrate(o);
                return _form(context);
              },
            ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.isEdit ? 'Edit role' : 'Post a role')),
      body: _form(context),
    );
  }

  Widget _form(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextFormField(
            controller: _title,
            decoration: const InputDecoration(
              labelText: 'Role title',
              hintText: 'e.g. Flutter Developer Intern',
            ),
            validator: (v) => Validators.required(v, field: 'Title'),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<OpportunityCategory>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              for (final c in OpportunityCategory.values)
                DropdownMenuItem(value: c, child: Text(c.label)),
            ],
            onChanged: (v) => setState(() => _category = v!),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<Commitment>(
            initialValue: _commitment,
            decoration: const InputDecoration(labelText: 'Commitment'),
            items: [
              for (final c in Commitment.values)
                DropdownMenuItem(value: c, child: Text(c.label)),
            ],
            onChanged: (v) => setState(() => _commitment = v!),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _location,
            decoration: const InputDecoration(labelText: 'Location'),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _description,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Description',
              alignLabelWithHint: true,
              hintText: 'Responsibilities, what success looks like, perks...',
            ),
            validator: (v) => Validators.required(v, field: 'Description'),
          ),
          const SizedBox(height: 16),
          TagInput(
            label: 'Required skills',
            hint: 'Add skills students should have',
            values: _skills,
            suggestions: kSkillSuggestions,
            onChanged: (v) => setState(() => _skills = v),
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
                : Text(widget.isEdit ? 'Save changes' : 'Publish role'),
          ),
        ],
      ),
    );
  }
}
