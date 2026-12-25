import 'package:equatable/equatable.dart';

abstract class Areaevent extends Equatable {
  const Areaevent();

  @override
  List<Object?> get props => [];
}

class StoreAreaEvent extends Areaevent {
  final Map<String, dynamic> jsonData;

  const StoreAreaEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}

class UpdateMainAreaEvent extends Areaevent {
  final Map<String, dynamic> jsonData;

  const UpdateMainAreaEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}

class UpdateSubAreaEvent extends Areaevent {
  final Map<String, dynamic> jsonData;

  const UpdateSubAreaEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}

class UpdateSmallerAreaEvent extends Areaevent {
  final Map<String, dynamic> jsonData;

  const UpdateSmallerAreaEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}

class UpdateSmallestAreaEvent extends Areaevent {
  final Map<String, dynamic> jsonData;

  const UpdateSmallestAreaEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}

class DeleteMainAreaEvent extends Areaevent {
  final Map<String, dynamic> jsonData;

  const DeleteMainAreaEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}

class DeleteSubAreaEvent extends Areaevent {
  final Map<String, dynamic> jsonData;

  const DeleteSubAreaEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}

class DeleteSmallerAreaEvent extends Areaevent {
  final Map<String, dynamic> jsonData;

  const DeleteSmallerAreaEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}



class DeleteSmallestAreaEvent extends Areaevent {
  final Map<String, dynamic> jsonData;

  const DeleteSmallestAreaEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}
