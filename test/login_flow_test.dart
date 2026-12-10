import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/features/auth/data/datasource/login_remote_data_source.dart';
import 'package:dropline/features/auth/data/model/login_response_model.dart';
import 'package:dropline/features/auth/data/repositories/login_repository_impl.dart';
import 'package:dropline/features/auth/domain/usecases/login_usecase.dart';
import 'package:dropline/features/auth/presentation/bloc/login_bloc.dart';
import 'package:dropline/features/auth/presentation/bloc/login_event.dart';
import 'package:dropline/features/auth/presentation/bloc/login_state.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRemote implements LoginRemoteDataSource {
  String? verifiedOtp;

  @override
  Future<LoginResponseModel> login({required String name, required String mobileNumber, required String mobileInfo, required String fcmToken, required String otp}) async =>
      const LoginResponseModel(status: true, message: 'OTP sent', result: [], otp: '4919');

  @override
  Future<LoginResponseModel> loginVerify({required String mobileNumber, required String otp}) async {
    verifiedOtp = otp;
    return LoginResponseModel(
      status: otp == '4919', message: '', otp: '',
      result: otp == '4919' ? [const LoginUserModel(
        userId: '3', name: 'Test', email: '', mobileNo: '0712345678',
        status: '', address: '', mobileInfo: '', fcmId: '', menuId: '',
      )] : [],
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('OTP request does not sign in; verification saves the session', () async {
    final remote = FakeRemote();
    final storage = SecureStorage.withStorage(const FlutterSecureStorage());
    final bloc = LoginBloc(LoginUseCase(LoginRepositoryImpl(remote, storage)));
    addTearDown(bloc.close);

    final sent = bloc.stream.firstWhere((state) => state.status == LoginStatus.otpSent);
    bloc.add(const SubmitLoginEvent(name: 'Test', mobileNumber: '0712345678'));
    expect((await sent).response!.otp, '4919');
    expect(await storage.readLoginResponse(), isNull);

    final verified = bloc.stream.firstWhere((state) => state.status == LoginStatus.success);
    bloc.add(const LoginVerifyEvent(mobileNumber: '0712345678', otp: '4919'));
    await verified;
    expect(remote.verifiedOtp, '4919');
    expect(await storage.getUserId(), '3');
  });

  test('incorrect OTP does not save a session', () async {
    final storage = SecureStorage.withStorage(const FlutterSecureStorage());
    final bloc = LoginBloc(LoginUseCase(LoginRepositoryImpl(FakeRemote(), storage)));
    addTearDown(bloc.close);
    final failed = bloc.stream.firstWhere((state) => state.status == LoginStatus.failure);
    bloc.add(const LoginVerifyEvent(mobileNumber: '0712345678', otp: '0000'));
    await failed;
    expect(await storage.readLoginResponse(), isNull);
  });
}
