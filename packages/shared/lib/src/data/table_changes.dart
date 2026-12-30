import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Emits when a row of [table] whose [column] is [value] changes, and each time
/// the connection is made, because changes may have been missed before it.
/// Listeners read the data again. Never emits an error.
Stream<void> tableChanges(
  SupabaseClient client, {
  required String table,
  required String column,
  required String value,
}) {
  final controller = StreamController<void>();
  late final RealtimeChannel channel;
  void emit() {
    if (!controller.isClosed) controller.add(null);
  }

  controller
    ..onListen = () {
      // A channel name can be used once at a time.
      channel = client
          .channel('$table-${const Uuid().v4()}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: column,
              value: value,
            ),
            callback: (_) => emit(),
          )
          // The channel is subscribed a moment before the database starts to
          // send changes, and longer when the server was idle. This event ends
          // that gap, in which changes are lost.
          .onSystemEvents((payload) {
            if (payload case {
              'extension': 'postgres_changes',
              'status': 'ok',
            }) {
              emit();
            }
          })
          .subscribe((status, _) {
            if (status == RealtimeSubscribeStatus.subscribed) emit();
          });
    }
    ..onCancel = () {
      unawaited(controller.close());
      unawaited(client.removeChannel(channel));
    };
  return controller.stream;
}
