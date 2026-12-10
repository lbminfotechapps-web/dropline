import 'package:dropline/features/projectevent/domain/entities/get_event_category_entity.dart';
import 'package:dropline/features/projectevent/domain/usecases/get_event_category_usecase.dart';
import 'package:dropline/features/projectevent/domain/usecases/submit_event_category_usecase.dart';
import 'package:dropline/features/projectevent/domain/usecases/submit_event_data_usecase.dart';
import 'package:dropline/features/projectevent/presentation/bloc/project_event_bloc.dart';
import 'package:dropline/features/projectevent/presentation/bloc/project_event_event.dart';
import 'package:dropline/features/projectevent/presentation/bloc/project_event_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _GetCategories extends Fake implements GetEventCategoryUsecase {
  _GetCategories(this.response);
  final GetEventCategoryEntity response;

  @override
  Future<GetEventCategoryEntity> call({
    required String loginUserId,
    required String projectId,
  }) async => response;
}

class _SubmitCategory extends Fake implements SubmitEventCategoryUsecase {}
class _SubmitEvents extends Fake implements SubmitEventDataUsecase {}

void main() {
  for (final testCase in [
    (message: 'No categories found', empty: true),
    (message: 'No data found', empty: true),
    (message: 'Database unavailable', empty: false),
  ]) {
    test('category response: ${testCase.message}', () async {
      final bloc = ProjectEventBloc(
        submitEventCategoryUsecase: _SubmitCategory(),
        getEventCategoryUsecase: _GetCategories(GetEventCategoryEntity(
          status: false,
          message: testCase.message,
          result: const [],
        )),
        submitEventDataUsecase: _SubmitEvents(),
      );
      addTearDown(bloc.close);
      final result = bloc.stream.firstWhere(
        (state) => state is GetEventCategorySuccess || state is GetEventCategoryError,
      );
      bloc.add(GetEventCategoryEvent(loginUserId: '1', projectId: '1'));
      final state = await result;
      if (testCase.empty) {
        expect(state, isA<GetEventCategorySuccess>());
        expect((state as GetEventCategorySuccess).response.result, isEmpty);
      } else {
        expect(state, isA<GetEventCategoryError>());
      }
    });
  }
}
