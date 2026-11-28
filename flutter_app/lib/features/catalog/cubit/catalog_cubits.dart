import '../../../core/core.dart';
import '../data/catalog_service.dart';

class HomeCubit extends AsyncCubit<HomeData> {
  HomeCubit(CatalogService service) : super(service.home);
}

class CategoriesCubit extends AsyncCubit<List<Category>> {
  CategoriesCubit(CatalogService service) : super(() => service.categories(tree: true));
}
