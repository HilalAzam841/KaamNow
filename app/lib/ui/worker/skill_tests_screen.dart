import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../widgets/language_button.dart';

/// A new worker's skills tests: one per service that has questions. Passing them all lets an admin approve them.
class SkillTestsScreen extends StatelessWidget {
  const SkillTestsScreen({super.key});

  Future<void> _start(BuildContext context, SkillTestRow row, Future<void> Function() reload) async {
    final api = context.read<Session>().api;
    final attempt = await runAction(context, () => api.startSkillTest(row.category));
    if (attempt == null || !context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => QuizScreen(attempt: attempt)));
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final api = context.read<Session>().api;
    return Scaffold(
      appBar: AppBar(title: Text(t.skillTests), actions: const [LanguageButton()]),
      body: PageBody(
        child: Loader<SkillTests>(
          load: api.mySkillTests,
          builder: (context, s, reload) {
            final theme = Theme.of(context);
            return RefreshIndicator(
              onRefresh: reload,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                if (s.tests.isEmpty)
                  Card(child: ListTile(leading: const Icon(Icons.check_circle), title: Text(t.noSkillTests)))
                else ...[
                  Text(t.skillTestIntro(s.questions, s.minutes, s.passPercent), style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  for (final row in s.tests) _row(context, row, reload),
                ],
              ]),
            );
          },
        ),
      ),
    );
  }

  Widget _row(BuildContext context, SkillTestRow row, Future<void> Function() reload) {
    final t = context.t;
    final theme = Theme.of(context);
    final waiting = row.retryAt != null && row.retryAt!.isAfter(DateTime.now());
    final subtitle = switch (row.status) {
      'passed' => t.skillPassed(row.percent ?? 0),
      'failed' => waiting
          ? '${t.skillFailed(row.percent ?? 0)} · ${t.skillRetryAt(when(row.retryAt))}'
          : t.skillFailed(row.percent ?? 0),
      'in_progress' => t.skillInProgress,
      _ => t.skillNotTaken,
    };
    return Card(
      child: ListTile(
        key: Key('skill-${row.category}'),
        leading: Icon(
          row.passed ? Icons.verified : row.status == 'failed' ? Icons.cancel_outlined : Icons.quiz_outlined,
          color: row.passed ? Colors.green : row.status == 'failed' ? theme.colorScheme.error : null,
        ),
        title: Text(row.categoryName),
        subtitle: Text(subtitle),
        trailing: row.passed
            ? null
            : FilledButton.tonal(
                key: Key('skill-start-${row.category}'),
                onPressed: waiting ? null : () => _start(context, row, reload),
                child: Text(switch (row.status) {
                  'in_progress' => t.continueTest,
                  'failed' => t.retryTest,
                  _ => t.startTest,
                }),
              ),
      ),
    );
  }
}

/// The quiz: every question on one page, a countdown, and Hand in.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.attempt});
  final SkillTestAttempt attempt;
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final List<int?> _answers = List.filled(widget.attempt.questions.length, null);
  Timer? _timer;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration get _left {
    final end = widget.attempt.expiresAt;
    if (end == null) return Duration.zero;
    final d = end.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  Future<void> _handIn() async {
    final t = context.t;
    if (_answers.any((a) => a == null)) return showInfo(context, t.answerAllQuestions);
    setState(() => _busy = true);
    final api = context.read<Session>().api;
    final result = await runAction(context, () => api.submitSkillTest(widget.attempt.id, [for (final a in _answers) a!]));
    if (!mounted) return;
    setState(() => _busy = false);
    if (result == null) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        key: const Key('quiz-result'),
        icon: Icon(result.passed == true ? Icons.verified : Icons.cancel_outlined,
            color: result.passed == true ? Colors.green : Theme.of(c).colorScheme.error),
        title: Text(result.passed == true ? t.testPassedTitle : t.testFailedTitle),
        content: Text([
          t.testScore(result.correct, result.total),
          if (result.passed != true && result.retryAt != null) t.skillRetryAt(when(result.retryAt)),
        ].join('\n')),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: Text(t.ok))],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final left = _left;
    final mm = left.inMinutes.toString().padLeft(2, '0');
    final ss = (left.inSeconds % 60).toString().padLeft(2, '0');
    final qs = widget.attempt.questions;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.attempt.categoryName),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: Text(t.timeLeft('$mm:$ss'), key: const Key('quiz-time'),
                  style: TextStyle(color: left.inMinutes < 2 ? theme.colorScheme.error : null)),
            ),
          ),
        ],
      ),
      body: PageBody(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          for (var i = 0; i < qs.length; i++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.questionOf(i + 1, qs.length), style: theme.textTheme.labelMedium),
                  const SizedBox(height: 4),
                  Text(qs[i].text, style: theme.textTheme.titleMedium),
                  RadioGroup<int>(
                    groupValue: _answers[i],
                    onChanged: (v) => setState(() => _answers[i] = v),
                    child: Column(children: [
                      for (var c = 0; c < qs[i].choices.length; c++)
                        RadioListTile<int>(
                          key: Key('q$i-c$c'),
                          contentPadding: EdgeInsets.zero,
                          value: c,
                          title: Text(qs[i].choices[c]),
                        ),
                    ]),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('quiz-submit'),
            onPressed: _busy || left == Duration.zero ? null : _handIn,
            child: _busy
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(t.handIn),
          ),
          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}
