import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:domain/domain.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ConnectivityRepository)
class ConnectivityRepositoryImpl implements ConnectivityRepository {
  @override
  Future<bool> isOnline() async {
    final result = await Connectivity().checkConnectivity();

    return result.any((r) => r != ConnectivityResult.none);
  }

  @override
  Future<bool> isOnUnmeteredNetwork() async {
    final result = await Connectivity().checkConnectivity();

    return result.any(
      (r) => r == ConnectivityResult.wifi || r == ConnectivityResult.ethernet,
    );
  }

  @override
  Stream<bool> watchOnline() async* {
    yield await isOnline();
    yield* Connectivity().onConnectivityChanged.map(
          (result) => result.any((r) => r != ConnectivityResult.none),
        );
  }
}
