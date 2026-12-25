import 'package:bloc/bloc.dart';
import 'package:burrr/features/entries/domain/usecases/get_all_entries.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_event.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_state.dart';

/// Loads every active payment for the "See all" page.
class AllEntriesBloc extends Bloc<AllEntriesEvent, AllEntriesState> {
  AllEntriesBloc({required GetAllEntries getAllEntries})
    : _getAllEntries = getAllEntries,
      super(const AllEntriesState()) {
    on<AllEntriesDataRequested>(_onDataRequested);
  }

  final GetAllEntries _getAllEntries;

  Future<void> _onDataRequested(
    AllEntriesDataRequested event,
    Emitter<AllEntriesState> emit,
  ) async {
    emit(state.copyWith(status: AllEntriesStatus.loading, failure: null));

    final result = await _getAllEntries();
    result.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(status: AllEntriesStatus.failure, failure: failure),
        );
      },
      (entries) {
        emit(
          state.copyWith(
            status: AllEntriesStatus.success,
            entries: entries,
            failure: null,
          ),
        );
      },
    );
  }
}
