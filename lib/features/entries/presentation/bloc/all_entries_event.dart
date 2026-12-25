import 'package:equatable/equatable.dart';

sealed class AllEntriesEvent extends Equatable {
  const AllEntriesEvent();

  @override
  List<Object> get props => [];
}

final class AllEntriesDataRequested extends AllEntriesEvent {
  const AllEntriesDataRequested();
}
