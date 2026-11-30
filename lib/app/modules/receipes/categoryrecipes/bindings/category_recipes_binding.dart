import 'package:get/get.dart';
import '../controllers/category_recipes_controller.dart';

class CategoryRecipesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CategoryRecipesController>(
      () => CategoryRecipesController(),
    );
  }
}
