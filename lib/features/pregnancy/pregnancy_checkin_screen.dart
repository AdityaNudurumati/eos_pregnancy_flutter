import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pregnancy_controller.dart';
import 'pregnancy_models.dart';
import 'widgets/guidance_result_card.dart';

class PregnancyCheckInScreen extends ConsumerStatefulWidget {
  const PregnancyCheckInScreen({super.key});

  @override
  ConsumerState<PregnancyCheckInScreen> createState() =>
      _PregnancyCheckInScreenState();
}

class _PregnancyCheckInScreenState
    extends ConsumerState<PregnancyCheckInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weekController = TextEditingController();
  final _notesController = TextEditingController();

  final Set<Symptom> _selectedSymptoms = {};
  Severity? _severity;

  // Inline error for the symptom multi-select (not a TextFormField).
  bool _symptomError = false;

  @override
  void dispose() {
    _weekController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    // Validate: week + severity via the Form; symptoms manually.
    final formOk = _formKey.currentState?.validate() ?? false;
    final symptomsOk = _selectedSymptoms.isNotEmpty;
    setState(() => _symptomError = !symptomsOk);
    if (!formOk || !symptomsOk) return;

    FocusScope.of(context).unfocus();

    final checkIn = PregnancyCheckIn(
      pregnancyWeek: int.parse(_weekController.text.trim()),
      symptoms: _selectedSymptoms.toList(),
      severity: _severity!,
      notes: _notesController.text,
    );
    ref.read(pregnancyControllerProvider.notifier).submit(checkIn);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pregnancyControllerProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pregnancy Check-In'),
        centerTitle: false,
      ),
      body: Center(
        // Responsive: cap width so it reads well on Flutter web too.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Log how you are feeling',
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'This helps you prepare for your next doctor visit. '
                  'It is not a diagnosis.',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
                const SizedBox(height: 24),

                _buildForm(theme),
                const SizedBox(height: 24),

                _buildSubmitButton(state),
                const SizedBox(height: 24),

                // Result / state area.
                _buildResultArea(state, theme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(ThemeData theme) {
    final isSubmitting = ref.watch(
      pregnancyControllerProvider.select((s) => s.isSubmitting),
    );

    return AbsorbPointer(
      absorbing: isSubmitting,
      child: Opacity(
        opacity: isSubmitting ? 0.6 : 1,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Pregnancy week (required) ---
              TextFormField(
                controller: _weekController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Pregnancy week *',
                  hintText: 'e.g. 12',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Pregnancy week is required.';
                  final week = int.tryParse(text);
                  if (week == null || week < 1 || week > 45) {
                    return 'Enter a week between 1 and 45.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // --- Symptoms multi-select (at least one required) ---
              Text('Symptoms *',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: Symptom.values.map((symptom) {
                  final selected = _selectedSymptoms.contains(symptom);
                  return FilterChip(
                    label: Text(symptom.label),
                    selected: selected,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          _selectedSymptoms.add(symptom);
                        } else {
                          _selectedSymptoms.remove(symptom);
                        }
                        if (_selectedSymptoms.isNotEmpty) _symptomError = false;
                      });
                    },
                  );
                }).toList(),
              ),
              if (_symptomError)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    'Please select at least one symptom.',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: 20),

              // --- Severity (required) ---
              Text('Severity *',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              FormField<Severity>(
                validator: (_) =>
                    _severity == null ? 'Severity is required.' : null,
                builder: (fieldState) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        children: Severity.values.map((severity) {
                          return ChoiceChip(
                            label: Text(severity.label),
                            selected: _severity == severity,
                            onSelected: (_) {
                              setState(() => _severity = severity);
                              fieldState.didChange(severity);
                            },
                          );
                        }).toList(),
                      ),
                      if (fieldState.hasError)
                        Padding(
                          padding: const EdgeInsets.only(top: 8, left: 4),
                          child: Text(
                            fieldState.errorText!,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: theme.colorScheme.error),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),

              // --- Notes (optional) ---
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Anything you want to remember for your visit',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton(PregnancyCheckInState state) {
    return FilledButton.icon(
      onPressed: state.isSubmitting ? null : _submit,
      icon: state.isSubmitting
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.send),
      label: Text(state.isSubmitting ? 'Generating guidance…' : 'Submit'),
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
    );
  }

  /// Renders the right widget for each state:
  /// initial -> empty placeholder, submitting -> loader, success -> card,
  /// saveFailed/guidanceFailed -> error banner with the correct retry action.
  Widget _buildResultArea(PregnancyCheckInState state, ThemeData theme) {
    switch (state.status) {
      case CheckInStatus.initial:
        return _EmptyGuidance(theme: theme);

      case CheckInStatus.submitting:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: CircularProgressIndicator()),
        );

      case CheckInStatus.success:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GuidanceResultCard(guidance: state.guidance!),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () =>
                  ref.read(pregnancyControllerProvider.notifier).reset(),
              icon: const Icon(Icons.refresh),
              label: const Text('New check-in'),
            ),
          ],
        );

      case CheckInStatus.saveFailed:
        return _ErrorBanner(
          message: state.errorMessage!,
          actionLabel: 'Try again',
          onAction: _submit,
        );

      case CheckInStatus.guidanceFailed:
        return _ErrorBanner(
          message: state.errorMessage!,
          actionLabel: 'Retry guidance',
          onAction: () =>
              ref.read(pregnancyControllerProvider.notifier).retryGuidance(),
        );
    }
  }
}

/// Empty-guidance state shown before the first submission.
class _EmptyGuidance extends StatelessWidget {
  const _EmptyGuidance({required this.theme});
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.health_and_safety_outlined,
              size: 40, color: theme.colorScheme.outline),
          const SizedBox(height: 12),
          Text(
            'Your guidance will appear here',
            style: theme.textTheme.titleSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Fill in the form above and submit to see safe, non-diagnostic '
            'guidance.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.outline),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Friendly error banner with a contextual retry action.
class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, color: theme.colorScheme.error),
              const SizedBox(width: 8),
              Expanded(
                child: Text(message, style: theme.textTheme.bodyMedium),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(actionLabel),
            ),
          ),
        ],
      ),
    );
  }
}
