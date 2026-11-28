import '../../../core/core.dart';
import 'user_service.dart';

class AddressesCubit extends AsyncCubit<List<Address>> {
  AddressesCubit(UserService service)
      : _service = service,
        super(service.addresses);

  final UserService _service;

  Future<String?> _run(Future<List<Address>> Function() action) async {
    try {
      setData(await action());
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  Future<String?> add(Address a) => _run(() => _service.addAddress(a));
  Future<String?> update(Address a) => _run(() => _service.updateAddress(a));
  Future<String?> remove(String id) => _run(() => _service.deleteAddress(id));
}
