import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../core/utils/app_assets.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../routes/app_routes.dart';
import '../controllers/dashboard_controller.dart';
import '../widgets/dashboard_shimmer.dart';
import '../widgets/greeting_header.dart';
import '../widgets/homemade_food_card.dart';
import '../widgets/meal_category_card.dart';
import '../widgets/recipe_card.dart';
import '../widgets/search_bar.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SafeArea(
        bottom: false,
        child: Obx(() {
          // Display shimmering skeleton while data is loading
          if (controller.isLoading.value) {
            return const DashboardShimmer();
          }

          return RefreshIndicator(
            onRefresh: controller.refreshDashboard,
            color: AppColors.primary,
            child: Column(
              children: [
                GreetingHeader(
                  greeting: controller.greetingMessage.value,
                  name: controller.userName.value,
                  unreadCount: controller.unreadNotificationCount.value,
                  onNotificationTap: () async {
                    await Get.toNamed(Routes.notification);
                    controller.fetchUnreadNotifications();
                  },
                ),
                const SizedBox(height: 8),

                // Scrollable Content
                Expanded(
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(
                      bottom: 100,
                    ), // Space for floating navbar
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DashboardSearchBar(
                          controller: controller.searchController,
                          onChanged: controller.onSearchChanged,
                          onSubmitted: controller.searchFoods,
                          onClear: controller.clearSearch,
                          isLoading: controller.isSearchLoading.value,
                        ),

                        if (controller.isSearching.value)
                          _buildSearchResultsSection(context)
                        else ...[
                          const SizedBox(height: 16),
                          GridView.count(
                            crossAxisCount: 4,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24.0,
                            ),
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 8,
                            childAspectRatio: 0.78,
                            children: [
                              MealCategoryCard(
                                title: 'Breakfast',
                                imagePath: AppAssets.homeBreakfastCardImage,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFFFF8EE),
                                    AppColors.backgroundNotification,
                                  ],
                                ),
                                onTap: () =>
                                    Get.toNamed(Routes.breakfastreceipes),
                              ),
                              MealCategoryCard(
                                title: 'Lunch',
                                imagePath: AppAssets.homeLunchCardImage,
                                color: const Color.fromRGBO(58, 143, 92, 0.1),
                                onTap: () => Get.toNamed(Routes.lunchreceipes),
                              ),
                              MealCategoryCard(
                                title: 'Dinner',
                                imagePath: AppAssets.homeDinnerCardImage,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFF5F0FF),
                                    Color(0xFFEDE8FF),
                                  ],
                                ),
                                onTap: () => Get.toNamed(Routes.dinnerreceipes),
                              ),
                              MealCategoryCard(
                                title: 'Snacks',
                                imagePath: AppAssets.homeSnacksCardImage,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFFFF0F0),
                                    Color(0xFFFFE8E8),
                                  ],
                                ),
                                onTap: () => Get.toNamed(Routes.snacksreceipes),
                              ),
                              MealCategoryCard(
                                title: 'Drinks',
                                imagePath: AppAssets.homeRecipeCardImage1,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFF0F9FF),
                                    Color(0xFFE0F2FE),
                                  ],
                                ),
                                onTap: () => Get.toNamed(Routes.drinksreceipes),
                              ),
                              MealCategoryCard(
                                title: 'Smoothies',
                                imagePath: AppAssets.homeRecipeCardImage2,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFFDF2F8),
                                    Color(0xFFFCE7F3),
                                  ],
                                ),
                                onTap: () =>
                                    Get.toNamed(Routes.smoothiesreceipes),
                              ),
                              MealCategoryCard(
                                title: 'Dessert',
                                imagePath: AppAssets.homeRecipeCardImage3,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFFFFBEB),
                                    Color(0xFFFEF3C7),
                                  ],
                                ),
                                onTap: () =>
                                    Get.toNamed(Routes.dessertreceipes),
                              ),
                              MealCategoryCard(
                                title: 'Sandwich',
                                imagePath: AppAssets.homeLunchCardImage,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFF7FEE7),
                                    Color(0xFFECFCCB),
                                  ],
                                ),
                                onTap: () =>
                                    Get.toNamed(Routes.sandwichreceipes),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // _buildSectionHeader(
                          //   title: "Today's Meal Plan",
                          //   subtitle: 'Your personalized meals for today',
                          // ),
                          // DailyPlanBanner(onViewPlanTap: () => Get.toNamed(Routes.mealplan)),
                          // const SizedBox(height: 16),
                          _buildSectionHeader(
                            title: 'Trending Meals',
                            actionLabel: 'See all',
                            onActionTap: () => Get.toNamed(
                              Routes.recommendedfood,
                              arguments: controller.recommendedFoods.toList(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildRecommendedList(),
                          const SizedBox(height: 24),

                          // _buildSectionHeader(
                          //   title: 'Shared Grocery',
                          //   actionLabel: 'Open List',
                          //   onActionTap: () {
                          //     if (Get.isRegistered<NavbarController>()) {
                          //       Get.find<NavbarController>().changePage(1);
                          //     } else {
                          //       Get.offAllNamed(Routes.navbar, arguments: {'tab': 1});
                          //     }
                          //   },
                          // ),
                          // SharedGroceryCard(
                          //   onTap: () {
                          //     if (Get.isRegistered<NavbarController>()) {
                          //       Get.find<NavbarController>().changePage(1);
                          //     } else {
                          //       Get.offAllNamed(Routes.navbar, arguments: {'tab': 1});
                          //     }
                          //   },
                          // ),
                          // const SizedBox(height: 16),

                          // _buildSectionHeader(
                          //   title: 'Homemade Food Near You',
                          //   subtitle: 'Neighbour kitchens - pickup or seller delivery',
                          //   actionLabel: 'See all',
                          //   onActionTap: () => Get.toNamed(
                          //     Routes.homemadefoodgrid,
                          //     arguments: controller.homemadeFoods.toList(),
                          //   ),
                          // ),
                          // const SizedBox(height: 12),
                          // _buildHomemadeList(),
                          // const SizedBox(height: 40), // Extra bottom padding
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSearchResultsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Search Results',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      controller.isSearchLoading.value
                          ? 'Searching for "${controller.searchQuery.value}"...'
                          : '${controller.searchResults.length} items found for "${controller.searchQuery.value}"',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: controller.clearSearch,
                child: Text(
                  'Clear',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (controller.isSearchLoading.value)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40.0),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        else if (controller.searchResults.isEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 20.0,
            ),
            padding: const EdgeInsets.all(28.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 48,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 12),
                Text(
                  'No items found',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'We couldn\'t find any food matching "${controller.searchQuery.value}". Try a different keyword like "Pizza", "Burger", or "Salad".',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            itemCount: controller.searchResults.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final food = controller.searchResults[index];
              return HomemadeFoodCard(
                width: double.infinity,
                margin: EdgeInsets.zero,
                title: food.name,
                subtitle: food.displaySeller,
                imagePath: food.firstImage.isNotEmpty
                    ? food.firstImage
                    : AppAssets.homeRecipeCardImage3,
                distance: food.sellerAddress.isNotEmpty
                    ? food.sellerAddress.split(',').first
                    : '1.0 km',
                rating: '${food.rating} (120)',
                price: '\$${food.price.toStringAsFixed(2)}',
                showAddButton: true,
                onAddTap: () => controller.addToCart(food),
                onViewDetailsTap: () =>
                    Get.toNamed(Routes.fooddetails, arguments: food),
              );
            },
          ),
        const SizedBox(height: 30),
      ],
    );
  }

  Widget _buildRecommendedList() {
    final foods = controller.recommendedFoods;
    if (foods.isEmpty) {
      return Container(
        height: 100,
        margin: const EdgeInsets.symmetric(horizontal: 24.0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: const Text(
          'No trending meals yet',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      );
    }

    return SizedBox(
      height: 250,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        itemCount: foods.length,
        itemBuilder: (context, index) {
          final food = foods[index];
          return RecipeCard(
            title: food.name,
            imagePath: food.firstImage.isNotEmpty
                ? food.firstImage
                : AppAssets.homeRecipeCardImage1,
            tag: food.category.isNotEmpty ? food.category : 'Chef special',
            time: food.preparationTime.isNotEmpty
                ? food.preparationTime
                : '20m',
            calories: food.calories,
            rating: food.rating,
            showAddButton: true,
            onAddTap: () => controller.addToCart(food),
            onTap: () => Get.toNamed(Routes.fooddetails, arguments: food),
          );
        },
      ),
    );
  }

  Widget _buildHomemadeList() {
    final foods = controller.homemadeFoods;
    if (foods.isEmpty) {
      return Container(
        height: 100,
        margin: const EdgeInsets.symmetric(horizontal: 24.0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: const Text(
          'No homemade foods available right now',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      );
    }

    return SizedBox(
      height: 330,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        itemCount: foods.length,
        itemBuilder: (context, index) {
          final food = foods[index];
          return HomemadeFoodCard(
            title: food.name,
            subtitle: food.displaySeller,
            imagePath: food.firstImage.isNotEmpty
                ? food.firstImage
                : AppAssets.homeRecipeCardImage3,
            distance: food.sellerAddress.isNotEmpty
                ? food.sellerAddress.split(',').first
                : '1.0 km',
            rating: '${food.rating} (120)',
            price: '\$${food.price.toStringAsFixed(2)}',
            showAddButton: true,
            onAddTap: () => controller.addToCart(food),
            onViewDetailsTap: () =>
                Get.toNamed(Routes.fooddetails, arguments: food),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    String? subtitle,
    String? actionLabel,
    VoidCallback? onActionTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null)
            GestureDetector(
              onTap: onActionTap ?? () {},
              child: Text(
                actionLabel,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
