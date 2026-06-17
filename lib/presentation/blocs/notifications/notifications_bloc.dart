import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hisabwalla/domain/entities/notification_entity.dart';
import 'package:hisabwalla/domain/usecases/fetch_notifications_usecase.dart';
import 'package:hisabwalla/domain/usecases/mark_notifications_read_usecase.dart';

part 'notifications_event.dart';
part 'notifications_state.dart';

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({
    required FetchNotificationsUseCase fetchNotificationsUseCase,
    required MarkNotificationsReadUseCase markNotificationsReadUseCase,
  })  : _fetchUseCase = fetchNotificationsUseCase,
        _markReadUseCase = markNotificationsReadUseCase,
        super(const NotificationsInitial()) {
    on<NotificationsStarted>(_onStarted);
    on<NotificationsRefreshed>(_onRefreshed);
  }

  final FetchNotificationsUseCase _fetchUseCase;
  final MarkNotificationsReadUseCase _markReadUseCase;

  Future<void> _onStarted(
    NotificationsStarted event,
    Emitter<NotificationsState> emit,
  ) async {
    await _load(emit);
  }

  Future<void> _onRefreshed(
    NotificationsRefreshed event,
    Emitter<NotificationsState> emit,
  ) async {
    await _load(emit);
  }

  Future<void> _load(Emitter<NotificationsState> emit) async {
    emit(const NotificationsLoading());

    final result = await _fetchUseCase();
    result.fold(
      (failure) => emit(NotificationsFailure(failure.message)),
      ((List<NotificationEntity>, int) data) {
        final notifications = data.$1;
        if (notifications.isEmpty) {
          emit(const NotificationsEmpty());
        } else {
          emit(NotificationsSuccess(notifications: notifications));
        }
        // Fire-and-forget: mark all as read in the background now that the
        // user has opened the inbox. Ignore failures — cosmetic operation.
        _markReadUseCase();
      },
    );
  }
}
