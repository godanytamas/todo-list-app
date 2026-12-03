import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../data/comments_repository.dart';
import '../domain/task_comment.dart';

final commentsRepositoryProvider = Provider<CommentsRepository>(
  (ref) => CommentsRepository(ref.watch(userStoreProvider)),
);

final taskCommentsProvider = StreamProvider.autoDispose
    .family<List<TaskComment>, String>(
      (ref, taskId) => ref.watch(commentsRepositoryProvider).watch(taskId),
    );
