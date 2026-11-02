import 'package:equatable/equatable.dart';

import '../../../students/data/models/student_model.dart';
import '../../data/models/qr_code_model.dart';
import '../../data/models/user_model.dart';

abstract class QRLoginState extends Equatable {
  const QRLoginState();

  @override
  List<Object?> get props => [];
}

class QRLoginInitial extends QRLoginState {}

class QRLoginLoading extends QRLoginState {}

class QRLoginScanning extends QRLoginState {}

class QRCodeValidating extends QRLoginState {}

class QRCodeValidated extends QRLoginState {
  final StudentModel student;

  const QRCodeValidated(this.student);

  @override
  List<Object?> get props => [student];
}

class QRLoginSuccess extends QRLoginState {
  final UserModel user;

  const QRLoginSuccess(this.user);

  @override
  List<Object?> get props => [user];
}

class QRLoginError extends QRLoginState {
  final String message;

  const QRLoginError(this.message);

  @override
  List<Object?> get props => [message];
}

class StudentCodeValidating extends QRLoginState {}

class StudentCodeValidated extends QRLoginState {
  final StudentModel student;

  const StudentCodeValidated(this.student);

  @override
  List<Object?> get props => [student];
}

class QRCodeGenerated extends QRLoginState {
  final QRCodeModel qrCode;

  const QRCodeGenerated(this.qrCode);

  @override
  List<Object?> get props => [qrCode];
}

class DeviceBindingLoading extends QRLoginState {}

class DeviceBindingSuccess extends QRLoginState {}

class DevicesLoaded extends QRLoginState {
  final List<DeviceBindingModel> devices;

  const DevicesLoaded(this.devices);

  @override
  List<Object?> get props => [devices];
}
