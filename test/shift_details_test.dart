import 'package:dropline/features/myMoney/data/model/shift_details_model.dart';
import 'package:dropline/features/myMoney/domain/usecase/myworkmoneyusecase.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkbloc.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkevent.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkstate.dart';
import 'package:flutter_test/flutter_test.dart';

final _response = ShiftDetailsResponseModel.fromJson({
  'status': true,
  'message': 'Shift details fetched successfully.',
  'result': {
    'project_id': '2', 'user_id': 15, 'total_shift_masters': 2,
    'total_rate': 320, 'total_hrs': 26.5,
    'shift_masters': [
      {'fld_proj_shift_master_id': '2', 'user_id': '15', 'project_id': '2',
       'rate': '200.00', 'day_type': 'Day', 'total_shifts': 1, 'total_hrs': 17.5,
       'shift_details': [{'fld_proj_shift_det_id': '2', 'shift_master_id': '2',
         'user_id': '15', 'project_id': '2', 'start_time': '09:00 AM',
         'end_time': '06:00 PM', 'break_time': '20', 'unpaid_break_time': '20',
         'days': 'Monday,Tuesday'}]},
      {'fld_proj_shift_master_id': '1', 'user_id': '15', 'project_id': '2',
       'rate': '120.00', 'day_type': 'Hour', 'total_shifts': 0, 'total_hrs': 9,
       'shift_details': []},
    ],
  },
});

class _Usecase extends Fake implements Myworkmoneyusecase {
  List<String>? arguments;
  @override
  Future<ShiftDetailsResponseModel> getShiftDetails(String userId, String projectId, String type, String fromDate, String toDate) async {
    arguments = [userId, projectId, type, fromDate, toDate];
    return _response;
  }
}

void main() {
  test('parses each rate group and its shifts', () {
    final result = _response.result!;
    expect(result.totalRate, 320);
    expect(result.totalHrs, 26.5);
    expect(result.shiftMasters, hasLength(2));
    expect(result.shiftMasters.first.shiftDetails.first.days, 'Monday,Tuesday');
    expect(result.shiftMasters.last.dayType, 'Hour');
  });

  test('GetShiftEvent forwards project, type and dates in the correct order', () async {
    final usecase = _Usecase();
    final bloc = Myworkbloc(myworkmoneyusecase: usecase);
    addTearDown(bloc.close);
    final completed = bloc.stream.firstWhere((state) => state.status == Myworkstatus.success);
    bloc.add(const GetShiftEvent('15', '2', '2026-01-01', '2026-01-31', 'custom'));
    final state = await completed;
    expect(usecase.arguments, ['15', '2', 'custom', '2026-01-01', '2026-01-31']);
    expect(state.shiftDetailsResponseEntity!.result!.totalHrs, 26.5);
  });
}
