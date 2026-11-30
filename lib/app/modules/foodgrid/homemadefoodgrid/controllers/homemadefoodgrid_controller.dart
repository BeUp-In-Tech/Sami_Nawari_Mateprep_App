import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../data/models/food_item_model.dart';
import '../../../../data/network/local_storage.dart';
import '../../../../data/network/network.dart';
import '../../../../data/network/url.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../dashboard/controllers/dashboard_controller.dart';

class HomemadefoodgridController extends GetxController {
  final isLoading = false.obs;
  final foods = <FoodItemModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    final cachedId = LocalStorage.idSync;
    if (cachedId != null) {
      LocalStorage.registerSellerInfo(userId: cachedId);
    }
    final user = LocalStorage.userSync;
    if (user != null) {
      LocalStorage.registerSellerInfo(
        userId: user['id']?.toString() ?? user['userId']?.toString(),
        ownerName: user['name']?.toString(),
      );
    }
    _loadInitialFoods();
  }

  bool isOwnFood(FoodItemModel food) {
    return LocalStorage.isOwnFood(food);
  }

  void _loadInitialFoods() {
    final args = Get.arguments;
    if (args is List<FoodItemModel> && args.isNotEmpty) {
      foods.assignAll(args);
      isLoading.value = false;
      return;
    } else if (args is List && args.isNotEmpty) {
      final list = args.whereType<FoodItemModel>().toList();
      if (list.isNotEmpty) {
        foods.assignAll(list);
        isLoading.value = false;
        return;
      }
    }

    if (Get.isRegistered<DashboardController>()) {
      final dashboardCtrl = Get.find<DashboardController>();
      if (dashboardCtrl.homemadeFoods.isNotEmpty) {
        foods.assignAll(dashboardCtrl.homemadeFoods);
        isLoading.value = false;
        return;
      }
    }

    fetchHomemadeFoods();
  }

  /// Fetches homemade food items from the backend API.
  Future<void> fetchHomemadeFoods() async {
    try {
      if (foods.isEmpty) {
        isLoading.value = true;
      }

      // 1. Fetch from /foods with limit
      final response = await NetworkCaller.getRequest(
        Urls.foods,
        queryParameters: {'limit': 20},
      );

      if (response.isSuccess && response.responseData != null) {
        final list = _parseFoodList(response.responseData);
        if (list.isNotEmpty) {
          foods.assignAll(list);
        }
      }
    } catch (e) {
      debugPrint('Error fetching homemade foods: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> addToCart(FoodItemModel food) async {
    try {
      final response = await NetworkCaller.postRequest(
        Urls.cart,
        body: {
          'foodId': food.id,
          'quantity': 1,
        },
      );
      Get.closeCurrentSnackbar();
      if (response.isSuccess) {
        Get.snackbar(
          'Added to Cart',
          '${food.name} added to your cart',
          snackPosition: SnackPosition.TOP,
          backgroundColor: AppColors.primary,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.all(16),
        );
        Get.toNamed(Routes.mycarts);
      } else {
        final errorMsg = response.errorMessage.isNotEmpty
            ? response.errorMessage
            : (response.message.isNotEmpty
                ? response.message
                : 'Could not add item to cart');
        Get.snackbar(
          'Error',
          errorMsg,
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.red.shade700,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.all(16),
          icon: const Icon(Icons.error_outline, color: Colors.white),
        );
      }
    } catch (e) {
      Get.closeCurrentSnackbar();
      Get.snackbar(
        'Error',
        'Failed to add item to cart: $e',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.all(16),
        icon: const Icon(Icons.error_outline, color: Colors.white),
      );
    }
  }

  List<FoodItemModel> _parseFoodList(dynamic rawResponse) {
    try {
      dynamic rawData;
      if (rawResponse is Map) {
        rawData = rawResponse['data'];
        if (rawData is Map && rawData['data'] is List) {
          rawData = rawData['data'];
        } else if (rawData is Map && rawData['items'] is List) {
          rawData = rawData['items'];
        }
      } else if (rawResponse is List) {
        rawData = rawResponse;
      }

      if (rawData is List) {
        return rawData
            .whereType<Map<String, dynamic>>()
            .map((item) => FoodItemModel.fromJson(item))
            .toList();
      }
    } catch (e) {
      debugPrint('Error parsing foods list: $e');
    }
    return [];
  }
}
