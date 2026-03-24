import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

// Events
abstract class NotificationsEvent extends Equatable {
  const NotificationsEvent();

  @override
  List<Object?> get props => [];
}

class LoadDueNotifications extends NotificationsEvent {}

// States
abstract class NotificationsState extends Equatable {
  const NotificationsState();

  @override
  List<Object?> get props => [];
}

class NotificationsInitial extends NotificationsState {}

class NotificationsLoading extends NotificationsState {}

class NotificationsLoaded extends NotificationsState {
  final List<DueNotification> notifications;

  const NotificationsLoaded(this.notifications);

  @override
  List<Object?> get props => [notifications];
}

class NotificationsError extends NotificationsState {
  final String message;

  const NotificationsError(this.message);

  @override
  List<Object?> get props => [message];
}

// Due Notification Model
class DueNotification extends Equatable {
  final String id;
  final String title;
  final String subtitle;
  final DateTime dueDate;
  final String type; // 'credit' or 'purchase'
  final double amount;

  const DueNotification({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.dueDate,
    required this.type,
    required this.amount,
  });

  @override
  List<Object?> get props => [id, title, subtitle, dueDate, type, amount];
}

// Bloc
class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc() : super(NotificationsInitial()) {
    on<LoadDueNotifications>(_onLoadDueNotifications);
  }

  Future<void> _onLoadDueNotifications(
    LoadDueNotifications event,
    Emitter<NotificationsState> emit,
  ) async {
    emit(NotificationsLoading());
    try {
      // Load due notifications - credit and purchase due dates
      // This is a placeholder implementation
      // In a real app, this would fetch from repositories
      emit(const NotificationsLoaded([]));
    } catch (e) {
      emit(NotificationsError(e.toString()));
    }
  }
}
