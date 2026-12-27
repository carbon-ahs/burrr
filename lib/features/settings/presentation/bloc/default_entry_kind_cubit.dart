import 'package:bloc/bloc.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:burrr/features/settings/domain/usecases/get_default_entry_kind.dart';
import 'package:burrr/features/settings/domain/usecases/set_default_entry_kind.dart';
import 'package:burrr/features/settings/presentation/bloc/default_entry_kind_state.dart';

/// Owns the user's default entry kind preference and persists changes.
class DefaultEntryKindCubit extends Cubit<DefaultEntryKindState> {
  DefaultEntryKindCubit({
    required GetDefaultEntryKind getDefaultEntryKind,
    required SetDefaultEntryKind setDefaultEntryKind,
  }) : _getDefaultEntryKind = getDefaultEntryKind,
       _setDefaultEntryKind = setDefaultEntryKind,
       super(const DefaultEntryKindState());

  final GetDefaultEntryKind _getDefaultEntryKind;
  final SetDefaultEntryKind _setDefaultEntryKind;

  Future<void> loadDefaultKind() async {
    final result = await _getDefaultEntryKind();
    result.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(
            status: DefaultEntryKindStatus.failure,
            failure: failure,
          ),
        );
      },
      (kind) {
        emit(
          state.copyWith(
            status: DefaultEntryKindStatus.ready,
            kind: kind,
            failure: null,
          ),
        );
      },
    );
  }

  Future<void> setDefaultKind(DefaultEntryKind kind) async {
    final result = await _setDefaultEntryKind(kind);
    result.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(
            status: DefaultEntryKindStatus.failure,
            failure: failure,
          ),
        );
      },
      (_) {
        emit(
          state.copyWith(
            status: DefaultEntryKindStatus.ready,
            kind: kind,
            failure: null,
          ),
        );
      },
    );
  }
}
