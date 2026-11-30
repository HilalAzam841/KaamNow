import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../models/admin_models.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import 'admin_common.dart';
import 'admin_shell.dart';

/// Questions for each service's skills test. New workers must pass the test for every service that has
/// questions before they can be verified.
class AdminSkillQuestionsScreen extends StatefulWidget {
  const AdminSkillQuestionsScreen({super.key});
  @override
  State<AdminSkillQuestionsScreen> createState() => _AdminSkillQuestionsScreenState();
}

class _AdminSkillQuestionsScreenState extends State<AdminSkillQuestionsScreen> {
  List<ServiceCategory> _categories = [];
  int? _category;
  final _loader = GlobalKey<LoaderState<List<AdminSkillQuestion>>>();

  @override
  void initState() {
    super.initState();
    context.read<Session>().api.categories().then((c) {
      if (mounted) setState(() => _categories = c);
    }).catchError((_) {});
  }

  Future<void> _edit(AdminSkillQuestion? q) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _QuestionDialog(question: q, categories: _categories, category: _category),
    );
    if (body == null || !mounted) return;
    final api = adminApi(context);
    await runAction(context, () => q == null ? api.createSkillQuestion(body) : api.updateSkillQuestion(q.id, body),
        success: 'Question saved.');
    await _loader.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) => AdminPage(
        title: 'Skill questions',
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(children: [
              Expanded(
                child: DropdownButtonFormField<int?>(
                  key: const Key('skill-filter'),
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Service'),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('All services')),
                    for (final c in _categories) DropdownMenuItem<int?>(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) {
                    setState(() => _category = v);
                    _loader.currentState?.reload();
                  },
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.tonalIcon(
                key: const Key('new-question'),
                onPressed: () => _edit(null),
                icon: const Icon(Icons.add),
                label: const Text('Add question'),
              ),
            ]),
          ),
          Expanded(
            child: Loader<List<AdminSkillQuestion>>(
              key: _loader,
              load: () => adminApi(context).skillQuestions(category: _category),
              builder: (context, qs, reload) => ListView(padding: const EdgeInsets.all(12), children: [
                const Text('New workers answer a few of these at random for each of their services, and must pass '
                    'before they can be verified. The number of questions and the pass mark are under Settings.'),
                const SizedBox(height: 8),
                if (qs.isEmpty) const Text('No questions yet. Services without questions need no test.'),
                for (final q in qs)
                  Card(
                    child: ListTile(
                      key: Key('question-${q.id}'),
                      title: Text('${q.text}${q.isActive ? '' : ' · switched off'}'),
                      subtitle: Text('${q.categoryName} · right answer: ${q.choices.elementAtOrNull(q.correctChoice) ?? '?'}'
                          '${q.textUr.isEmpty ? ' · no Urdu' : ''}'),
                      trailing: IconButton(icon: const Icon(Icons.edit), tooltip: 'Edit', onPressed: () => _edit(q)),
                    ),
                  ),
              ]),
            ),
          ),
        ]),
      );
}

class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog({required this.question, required this.categories, this.category});
  final AdminSkillQuestion? question;
  final List<ServiceCategory> categories;
  final int? category;
  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  late int? _category = widget.question?.category ?? widget.category;
  late final _text = TextEditingController(text: widget.question?.text ?? '');
  late final _textUr = TextEditingController(text: widget.question?.textUr ?? '');
  late final _choices = [
    for (var i = 0; i < 4; i++) TextEditingController(text: widget.question?.choices.elementAtOrNull(i) ?? ''),
  ];
  late final _choicesUr = [
    for (var i = 0; i < 4; i++) TextEditingController(text: widget.question?.choicesUr.elementAtOrNull(i) ?? ''),
  ];
  late int _correct = widget.question?.correctChoice ?? 0;
  late bool _active = widget.question?.isActive ?? true;
  String? _error;

  void _save() {
    final filled = [for (var i = 0; i < 4; i++) if (_choices[i].text.trim().isNotEmpty) i];
    if (_category == null || _text.text.trim().isEmpty) {
      return setState(() => _error = 'Pick a service and write the question.');
    }
    if (filled.length < 2 || filled.last != filled.length - 1) {
      return setState(() => _error = 'Fill in at least two answers, from the top.');
    }
    if (!filled.contains(_correct)) return setState(() => _error = 'Mark which answer is right.');
    final ur = [for (final i in filled) _choicesUr[i].text.trim()];
    Navigator.pop(context, <String, dynamic>{
      'category': _category,
      'text': _text.text.trim(),
      'text_ur': _textUr.text.trim(),
      'choices': [for (final i in filled) _choices[i].text.trim()],
      'choices_ur': ur.every((s) => s.isEmpty) ? <String>[] : ur,
      'correct_choice': _correct,
      'is_active': _active,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.question == null ? 'Add question' : 'Edit question'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            DropdownButtonFormField<int>(
              key: const Key('q-category'),
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Service'),
              items: [for (final c in widget.categories) DropdownMenuItem(value: c.id, child: Text(c.name))],
              onChanged: (v) => setState(() => _category = v),
            ),
            const SizedBox(height: 12),
            TextField(key: const Key('q-text'), controller: _text, decoration: const InputDecoration(labelText: 'Question')),
            const SizedBox(height: 12),
            TextField(
                key: const Key('q-text-ur'), controller: _textUr, decoration: const InputDecoration(labelText: 'Urdu question (optional)')),
            const SizedBox(height: 12),
            const Text('Answers: tick the right one. Leave the last ones empty for fewer than four.'),
            RadioGroup<int>(
              groupValue: _correct,
              onChanged: (v) => setState(() => _correct = v ?? 0),
              child: Column(children: [
                for (var i = 0; i < 4; i++)
                  Row(children: [
                    Radio<int>(key: Key('q-correct-$i'), value: i),
                    Expanded(
                      child: TextField(
                          key: Key('q-choice-$i'), controller: _choices[i], decoration: InputDecoration(labelText: 'Answer ${i + 1}')),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                          key: Key('q-choice-ur-$i'), controller: _choicesUr[i], decoration: const InputDecoration(labelText: 'Urdu')),
                    ),
                  ]),
              ]),
            ),
            SwitchListTile(
              key: const Key('q-active'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Asked in tests'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            if (_error != null) Text(_error!, key: const Key('q-error'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(key: const Key('q-save'), onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
