import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../strings.dart';
import '../widgets.dart';
import '../glass_theme.dart';

class SignupSuggestion {
  const SignupSuggestion(
    this.label,
    this.reason,
    this.icon,
    this.actionKey,
    this.onAction,
  );
  final String label, reason, actionKey;
  final IconData icon;
  final Future<void> Function() onAction;
}

class SignupSuggestions extends StatelessWidget {
  const SignupSuggestions({
    super.key,
    required this.groups,
    required this.people,
    required this.onContinue,
  });
  final List<SignupSuggestion> groups, people;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => GlassBackground(
    child: Scaffold(
      appBar: AppBar(
        title: Text(T('suggest_title')),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              T('suggest_body'),
              style: TextStyle(color: Theme.of(context).hintColor),
            ),
            if (groups.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                T('suggest_groups'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final entry in groups)
                _SuggestionRow(key: ObjectKey(entry), entry: entry),
            ],
            if (people.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                T('suggest_people'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final entry in people)
                _SuggestionRow(key: ObjectKey(entry), entry: entry),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              TextButton(onPressed: onContinue, child: Text(T('suggest_skip'))),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onContinue,
                  child: Text(T('suggest_continue')),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SuggestionRow extends StatefulWidget {
  const _SuggestionRow({super.key, required this.entry});
  final SignupSuggestion entry;
  @override
  State<_SuggestionRow> createState() => _SuggestionRowState();
}

class _SuggestionRowState extends State<_SuggestionRow> {
  bool working = false, done = false;
  Future<void> tap() async {
    setState(() => working = true);
    try {
      await widget.entry.onAction();
      if (mounted) setState(() => done = true);
    } catch (_) {
      if (mounted) toast(context, T('error_generic'), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(e.icon, color: accentOn(context), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    e.reason,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            if (done)
              Tooltip(
                message: T('suggest_done'),
                child: Icon(Icons.check_rounded, color: accentOn(context)),
              )
            else
              FilledButton.tonal(
                onPressed: working ? null : tap,
                child: Text(T(e.actionKey)),
              ),
          ],
        ),
      ),
    );
  }
}

class LiveSignupSuggestions extends StatefulWidget {
  const LiveSignupSuggestions({super.key});
  @override
  State<LiveSignupSuggestions> createState() => _LiveSignupSuggestionsState();
}

class _LiveSignupSuggestionsState extends State<LiveSignupSuggestions> {
  late final AppState state = context.read<AppState>();
  late final Future<Map<String, dynamic>> suggestions = state.api
      .signupSuggestions()
      .timeout(const Duration(seconds: 6));
  Map<String, dynamic>? rendered;
  String? renderedLanguage;
  List<SignupSuggestion> groups = const [], people = const [];
  bool leaving = false;

  void leave() {
    if (leaving) return;
    leaving = true;
    state.finishSignupSuggestions();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: suggestions,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const DairaLoader(),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: leave,
                  child: Text(state.t('suggest_skip')),
                ),
              ],
            ),
          ),
        );
      }
      final data = snapshot.data ?? const <String, dynamic>{};
      if (!identical(rendered, data) || renderedLanguage != state.lang) {
        rendered = data;
        renderedLanguage = state.lang;
        groups = [
          for (final item in (data['groups'] as List? ?? const []))
            SignupSuggestion(
              '${item['name']}',
              state.t('suggest_${item['reason']}'),
              item['reason'] == 'area'
                  ? Icons.location_on_rounded
                  : Icons.groups_rounded,
              'suggest_join',
              () async {
                await state.api.joinSuggestedGroup((item['id'] as num).toInt());
                await state.refreshConvs();
              },
            ),
        ];
        people = [
          for (final item in (data['people'] as List? ?? const []))
            SignupSuggestion(
              '${item['name']}',
              state.t('suggest_${item['reason']}'),
              Icons.person_outline_rounded,
              'suggest_add',
              () async {
                await state.api.friendRequest('${item['id']}');
              },
            ),
        ];
      }
      if (groups.isEmpty && people.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) leave();
        });
        return const Scaffold(body: Center(child: DairaLoader()));
      }
      return SignupSuggestions(
        groups: groups,
        people: people,
        onContinue: leave,
      );
    },
  );
}
