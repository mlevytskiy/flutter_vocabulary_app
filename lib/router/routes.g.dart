// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
      $menuShellRoute,
      $collectionProgressRoute,
      $folderProgressRoute,
      $learningReminderRoute,
      $scanQrRoute,
      $accountRoute,
      $cloneChangesRoute,
      $pendingScanRoute,
    ];

RouteBase get $menuShellRoute => StatefulShellRouteData.$route(
      factory: $MenuShellRouteExtension._fromState,
      branches: [
        StatefulShellBranchData.$branch(
          routes: [
            GoRouteData.$route(
              path: '/',
              hasOverriddenOnExit: false,
              factory: $CollectionsRoute._fromState,
              routes: [
                GoRouteData.$route(
                  path: 'recycle-bin',
                  hasOverriddenOnExit: false,
                  factory: $RecycleBinRoute._fromState,
                ),
                GoRouteData.$route(
                  path: 'collections-settings',
                  hasOverriddenOnExit: false,
                  factory: $CollectionsSettingsRoute._fromState,
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranchData.$branch(
          routes: [
            GoRouteData.$route(
              path: '/words',
              hasOverriddenOnExit: false,
              factory: $WordsRoute._fromState,
              routes: [
                GoRouteData.$route(
                  path: 'table',
                  hasOverriddenOnExit: false,
                  factory: $WordsTableRoute._fromState,
                  routes: [
                    GoRouteData.$route(
                      path: 'learn',
                      hasOverriddenOnExit: false,
                      parentNavigatorKey: LearnRoute.$parentNavigatorKey,
                      factory: $LearnRoute._fromState,
                      routes: [
                        GoRouteData.$route(
                          path: 'soon',
                          hasOverriddenOnExit: false,
                          parentNavigatorKey:
                              ComingSoonRoute.$parentNavigatorKey,
                          factory: $ComingSoonRoute._fromState,
                        ),
                        GoRouteData.$route(
                          path: 'story',
                          hasOverriddenOnExit: false,
                          parentNavigatorKey: StoryRoute.$parentNavigatorKey,
                          factory: $StoryRoute._fromState,
                        ),
                        GoRouteData.$route(
                          path: 'exercise',
                          hasOverriddenOnExit: false,
                          parentNavigatorKey: ExerciseRoute.$parentNavigatorKey,
                          factory: $ExerciseRoute._fromState,
                        ),
                        GoRouteData.$route(
                          path: 'dialogue',
                          hasOverriddenOnExit: false,
                          parentNavigatorKey: DialogueRoute.$parentNavigatorKey,
                          factory: $DialogueRoute._fromState,
                        ),
                      ],
                    ),
                    GoRouteData.$route(
                      path: 'flow',
                      hasOverriddenOnExit: false,
                      parentNavigatorKey: LearnFlowRoute.$parentNavigatorKey,
                      factory: $LearnFlowRoute._fromState,
                    ),
                    GoRouteData.$route(
                      path: 'session',
                      hasOverriddenOnExit: false,
                      parentNavigatorKey:
                          LearningSessionRoute.$parentNavigatorKey,
                      factory: $LearningSessionRoute._fromState,
                    ),
                    GoRouteData.$route(
                      path: 'talk',
                      hasOverriddenOnExit: false,
                      parentNavigatorKey: TalkRoute.$parentNavigatorKey,
                      factory: $TalkRoute._fromState,
                    ),
                    GoRouteData.$route(
                      path: 'gap-read',
                      hasOverriddenOnExit: false,
                      parentNavigatorKey: GapReadRoute.$parentNavigatorKey,
                      factory: $GapReadRoute._fromState,
                    ),
                    GoRouteData.$route(
                      path: 'results',
                      hasOverriddenOnExit: false,
                      parentNavigatorKey:
                          SessionResultsRoute.$parentNavigatorKey,
                      factory: $SessionResultsRoute._fromState,
                    ),
                    GoRouteData.$route(
                      path: 'learn-settings',
                      hasOverriddenOnExit: false,
                      parentNavigatorKey:
                          LearnSettingsRoute.$parentNavigatorKey,
                      factory: $LearnSettingsRoute._fromState,
                    ),
                    GoRouteData.$route(
                      path: 'settings',
                      hasOverriddenOnExit: false,
                      factory: $WordsSettingsRoute._fromState,
                      routes: [
                        GoRouteData.$route(
                          path: 'runs',
                          hasOverriddenOnExit: false,
                          factory: $StoryRunsRoute._fromState,
                          routes: [
                            GoRouteData.$route(
                              path: ':runId',
                              hasOverriddenOnExit: false,
                              factory: $StoryRunRoute._fromState,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                GoRouteData.$route(
                  path: 'notes',
                  hasOverriddenOnExit: false,
                  factory: $NotesRoute._fromState,
                ),
                GoRouteData.$route(
                  path: 'photo/:sourceId',
                  hasOverriddenOnExit: false,
                  factory: $PhotoViewerRoute._fromState,
                ),
                GoRouteData.$route(
                  path: 'settings',
                  hasOverriddenOnExit: false,
                  factory: $SettingsRoute._fromState,
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranchData.$branch(
          routes: [
            GoRouteData.$route(
              path: '/learning-now',
              hasOverriddenOnExit: false,
              factory: $LearningNowRoute._fromState,
            ),
          ],
        ),
        StatefulShellBranchData.$branch(
          routes: [
            GoRouteData.$route(
              path: '/app-settings',
              hasOverriddenOnExit: false,
              factory: $AppSettingsRoute._fromState,
            ),
          ],
        ),
      ],
    );

extension $MenuShellRouteExtension on MenuShellRoute {
  static MenuShellRoute _fromState(GoRouterState state) =>
      const MenuShellRoute();
}

mixin $CollectionsRoute on GoRouteData {
  static CollectionsRoute _fromState(GoRouterState state) => CollectionsRoute(
        tagKind: _$convertMapValue(
            'tag-kind', state.uri.queryParameters, _$TagKindEnumMap._$fromName),
        tag: state.uri.queryParameters['tag'],
      );

  CollectionsRoute get _self => this as CollectionsRoute;

  @override
  String get location => GoRouteData.$location(
        '/',
        queryParams: {
          if (_self.tagKind != null)
            'tag-kind': _$TagKindEnumMap[_self.tagKind!],
          if (_self.tag != null) 'tag': _self.tag,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

const _$TagKindEnumMap = {
  TagKind.origin: 'origin',
  TagKind.topic: 'topic',
};

mixin $RecycleBinRoute on GoRouteData {
  static RecycleBinRoute _fromState(GoRouterState state) =>
      const RecycleBinRoute();

  @override
  String get location => GoRouteData.$location(
        '/recycle-bin',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CollectionsSettingsRoute on GoRouteData {
  static CollectionsSettingsRoute _fromState(GoRouterState state) =>
      const CollectionsSettingsRoute();

  @override
  String get location => GoRouteData.$location(
        '/collections-settings',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $WordsRoute on GoRouteData {
  static WordsRoute _fromState(GoRouterState state) => const WordsRoute();

  @override
  String get location => GoRouteData.$location(
        '/words',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $WordsTableRoute on GoRouteData {
  static WordsTableRoute _fromState(GoRouterState state) => WordsTableRoute(
        collectionId: state.uri.queryParameters['collection-id'],
      );

  WordsTableRoute get _self => this as WordsTableRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table',
        queryParams: {
          if (_self.collectionId != null) 'collection-id': _self.collectionId,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $LearnRoute on GoRouteData {
  static LearnRoute _fromState(GoRouterState state) => LearnRoute(
        collectionId: state.uri.queryParameters['collection-id'],
        exercise: state.uri.queryParameters['exercise'],
      );

  LearnRoute get _self => this as LearnRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/learn',
        queryParams: {
          if (_self.collectionId != null) 'collection-id': _self.collectionId,
          if (_self.exercise != null) 'exercise': _self.exercise,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ComingSoonRoute on GoRouteData {
  static ComingSoonRoute _fromState(GoRouterState state) => ComingSoonRoute(
        exercise: state.uri.queryParameters['exercise']!,
      );

  ComingSoonRoute get _self => this as ComingSoonRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/learn/soon',
        queryParams: {
          'exercise': _self.exercise,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $StoryRoute on GoRouteData {
  static StoryRoute _fromState(GoRouterState state) => StoryRoute(
        collectionId: state.uri.queryParameters['collection-id'],
        groupId: state.uri.queryParameters['group-id']!,
      );

  StoryRoute get _self => this as StoryRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/learn/story',
        queryParams: {
          if (_self.collectionId != null) 'collection-id': _self.collectionId,
          'group-id': _self.groupId,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ExerciseRoute on GoRouteData {
  static ExerciseRoute _fromState(GoRouterState state) => ExerciseRoute(
        collectionId: state.uri.queryParameters['collection-id'],
        exercise: state.uri.queryParameters['exercise']!,
        groupId: state.uri.queryParameters['group-id']!,
      );

  ExerciseRoute get _self => this as ExerciseRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/learn/exercise',
        queryParams: {
          if (_self.collectionId != null) 'collection-id': _self.collectionId,
          'exercise': _self.exercise,
          'group-id': _self.groupId,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $DialogueRoute on GoRouteData {
  static DialogueRoute _fromState(GoRouterState state) => DialogueRoute(
        collectionId: state.uri.queryParameters['collection-id'],
        groupId: state.uri.queryParameters['group-id']!,
      );

  DialogueRoute get _self => this as DialogueRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/learn/dialogue',
        queryParams: {
          if (_self.collectionId != null) 'collection-id': _self.collectionId,
          'group-id': _self.groupId,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $LearnFlowRoute on GoRouteData {
  static LearnFlowRoute _fromState(GoRouterState state) => LearnFlowRoute(
        collectionId: state.uri.queryParameters['collection-id']!,
      );

  LearnFlowRoute get _self => this as LearnFlowRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/flow',
        queryParams: {
          'collection-id': _self.collectionId,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $LearningSessionRoute on GoRouteData {
  static LearningSessionRoute _fromState(GoRouterState state) =>
      LearningSessionRoute(
        collectionId: state.uri.queryParameters['collection-id'],
        split: _$convertMapValue(
                'split', state.uri.queryParameters, _$boolConverter) ??
            true,
        rowIds: state.uri.queryParameters['row-ids'],
        skipGroup: _$convertMapValue(
            'skip-group', state.uri.queryParameters, int.tryParse),
      );

  LearningSessionRoute get _self => this as LearningSessionRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/session',
        queryParams: {
          if (_self.collectionId != null) 'collection-id': _self.collectionId,
          if (_self.split != true) 'split': _self.split.toString(),
          if (_self.rowIds != null) 'row-ids': _self.rowIds,
          if (_self.skipGroup != null)
            'skip-group': _self.skipGroup!.toString(),
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $TalkRoute on GoRouteData {
  static TalkRoute _fromState(GoRouterState state) => TalkRoute(
        collectionId: state.uri.queryParameters['collection-id'],
        split: _$convertMapValue(
                'split', state.uri.queryParameters, _$boolConverter) ??
            true,
        learnFlow: _$convertMapValue(
                'learn-flow', state.uri.queryParameters, _$boolConverter) ??
            false,
      );

  TalkRoute get _self => this as TalkRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/talk',
        queryParams: {
          if (_self.collectionId != null) 'collection-id': _self.collectionId,
          if (_self.split != true) 'split': _self.split.toString(),
          if (_self.learnFlow != false)
            'learn-flow': _self.learnFlow.toString(),
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $GapReadRoute on GoRouteData {
  static GapReadRoute _fromState(GoRouterState state) => GapReadRoute(
        collectionId: state.uri.queryParameters['collection-id']!,
      );

  GapReadRoute get _self => this as GapReadRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/gap-read',
        queryParams: {
          'collection-id': _self.collectionId,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $SessionResultsRoute on GoRouteData {
  static SessionResultsRoute _fromState(GoRouterState state) =>
      SessionResultsRoute(
        collectionId: state.uri.queryParameters['collection-id'],
      );

  SessionResultsRoute get _self => this as SessionResultsRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/results',
        queryParams: {
          if (_self.collectionId != null) 'collection-id': _self.collectionId,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $LearnSettingsRoute on GoRouteData {
  static LearnSettingsRoute _fromState(GoRouterState state) =>
      LearnSettingsRoute(
        collectionId: state.uri.queryParameters['collection-id'],
      );

  LearnSettingsRoute get _self => this as LearnSettingsRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/learn-settings',
        queryParams: {
          if (_self.collectionId != null) 'collection-id': _self.collectionId,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $WordsSettingsRoute on GoRouteData {
  static WordsSettingsRoute _fromState(GoRouterState state) =>
      WordsSettingsRoute(
        collectionId: state.uri.queryParameters['collection-id'],
      );

  WordsSettingsRoute get _self => this as WordsSettingsRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/settings',
        queryParams: {
          if (_self.collectionId != null) 'collection-id': _self.collectionId,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $StoryRunsRoute on GoRouteData {
  static StoryRunsRoute _fromState(GoRouterState state) =>
      const StoryRunsRoute();

  @override
  String get location => GoRouteData.$location(
        '/words/table/settings/runs',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $StoryRunRoute on GoRouteData {
  static StoryRunRoute _fromState(GoRouterState state) => StoryRunRoute(
        runId: state.pathParameters['runId']!,
      );

  StoryRunRoute get _self => this as StoryRunRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/table/settings/runs/${Uri.encodeComponent(_self.runId)}',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $NotesRoute on GoRouteData {
  static NotesRoute _fromState(GoRouterState state) => NotesRoute(
        selectedId: state.uri.queryParameters['selected-id'],
      );

  NotesRoute get _self => this as NotesRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/notes',
        queryParams: {
          if (_self.selectedId != null) 'selected-id': _self.selectedId,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $PhotoViewerRoute on GoRouteData {
  static PhotoViewerRoute _fromState(GoRouterState state) => PhotoViewerRoute(
        sourceId: state.pathParameters['sourceId']!,
      );

  PhotoViewerRoute get _self => this as PhotoViewerRoute;

  @override
  String get location => GoRouteData.$location(
        '/words/photo/${Uri.encodeComponent(_self.sourceId)}',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $SettingsRoute on GoRouteData {
  static SettingsRoute _fromState(GoRouterState state) => const SettingsRoute();

  @override
  String get location => GoRouteData.$location(
        '/words/settings',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $LearningNowRoute on GoRouteData {
  static LearningNowRoute _fromState(GoRouterState state) =>
      const LearningNowRoute();

  @override
  String get location => GoRouteData.$location(
        '/learning-now',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $AppSettingsRoute on GoRouteData {
  static AppSettingsRoute _fromState(GoRouterState state) =>
      const AppSettingsRoute();

  @override
  String get location => GoRouteData.$location(
        '/app-settings',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

T? _$convertMapValue<T>(
  String key,
  Map<String, String> map,
  T? Function(String) converter,
) {
  final value = map[key];
  return value == null ? null : converter(value);
}

extension<T extends Enum> on Map<T, String> {
  T? _$fromName(String? value) =>
      entries.where((element) => element.value == value).firstOrNull?.key;
}

bool _$boolConverter(String value) {
  switch (value) {
    case 'true':
      return true;
    case 'false':
      return false;
    default:
      throw UnsupportedError('Cannot convert "$value" into a bool.');
  }
}

RouteBase get $collectionProgressRoute => GoRouteData.$route(
      path: '/progress/collection/:collectionId',
      hasOverriddenOnExit: false,
      factory: $CollectionProgressRoute._fromState,
    );

mixin $CollectionProgressRoute on GoRouteData {
  static CollectionProgressRoute _fromState(GoRouterState state) =>
      CollectionProgressRoute(
        collectionId: state.pathParameters['collectionId']!,
      );

  CollectionProgressRoute get _self => this as CollectionProgressRoute;

  @override
  String get location => GoRouteData.$location(
        '/progress/collection/${Uri.encodeComponent(_self.collectionId)}',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $folderProgressRoute => GoRouteData.$route(
      path: '/progress/folder/:folderId',
      hasOverriddenOnExit: false,
      factory: $FolderProgressRoute._fromState,
    );

mixin $FolderProgressRoute on GoRouteData {
  static FolderProgressRoute _fromState(GoRouterState state) =>
      FolderProgressRoute(
        folderId: state.pathParameters['folderId']!,
      );

  FolderProgressRoute get _self => this as FolderProgressRoute;

  @override
  String get location => GoRouteData.$location(
        '/progress/folder/${Uri.encodeComponent(_self.folderId)}',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $learningReminderRoute => GoRouteData.$route(
      path: '/reminder',
      hasOverriddenOnExit: false,
      factory: $LearningReminderRoute._fromState,
    );

mixin $LearningReminderRoute on GoRouteData {
  static LearningReminderRoute _fromState(GoRouterState state) =>
      const LearningReminderRoute();

  @override
  String get location => GoRouteData.$location(
        '/reminder',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $scanQrRoute => GoRouteData.$route(
      path: '/scan-qr',
      hasOverriddenOnExit: false,
      factory: $ScanQrRoute._fromState,
    );

mixin $ScanQrRoute on GoRouteData {
  static ScanQrRoute _fromState(GoRouterState state) => const ScanQrRoute();

  @override
  String get location => GoRouteData.$location(
        '/scan-qr',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $accountRoute => GoRouteData.$route(
      path: '/account',
      hasOverriddenOnExit: false,
      factory: $AccountRoute._fromState,
      routes: [
        GoRouteData.$route(
          path: 'register',
          hasOverriddenOnExit: false,
          factory: $AccountRegisterRoute._fromState,
        ),
      ],
    );

mixin $AccountRoute on GoRouteData {
  static AccountRoute _fromState(GoRouterState state) => const AccountRoute();

  @override
  String get location => GoRouteData.$location(
        '/account',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $AccountRegisterRoute on GoRouteData {
  static AccountRegisterRoute _fromState(GoRouterState state) =>
      const AccountRegisterRoute();

  @override
  String get location => GoRouteData.$location(
        '/account/register',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $cloneChangesRoute => GoRouteData.$route(
      path: '/clone-changes/:collectionId',
      hasOverriddenOnExit: false,
      factory: $CloneChangesRoute._fromState,
    );

mixin $CloneChangesRoute on GoRouteData {
  static CloneChangesRoute _fromState(GoRouterState state) => CloneChangesRoute(
        collectionId: state.pathParameters['collectionId']!,
      );

  CloneChangesRoute get _self => this as CloneChangesRoute;

  @override
  String get location => GoRouteData.$location(
        '/clone-changes/${Uri.encodeComponent(_self.collectionId)}',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $pendingScanRoute => GoRouteData.$route(
      path: '/s/:id',
      hasOverriddenOnExit: false,
      factory: $PendingScanRoute._fromState,
    );

mixin $PendingScanRoute on GoRouteData {
  static PendingScanRoute _fromState(GoRouterState state) => PendingScanRoute(
        id: state.pathParameters['id']!,
      );

  PendingScanRoute get _self => this as PendingScanRoute;

  @override
  String get location => GoRouteData.$location(
        '/s/${Uri.encodeComponent(_self.id)}',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}
