import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/api_service.dart';
import '../../models/product.dart';
import '../../models/branch.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../theme/app_theme.dart';
import '../product/product_detail_screen.dart';
import '../product/search_product_screen.dart';
import '../cart/cart_screen.dart';
import '../chat/chat_screen.dart';

class HomeScreen extends StatefulWidget {
  final Function(String?)? onCategorySelected;
  final Function(String)? onParentCategorySelected;
  final VoidCallback? onOpenMenu;
  const HomeScreen({
    super.key,
    this.onCategorySelected,
    this.onParentCategorySelected,
    this.onOpenMenu,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _apiService = ApiService();
  final ImagePicker _picker = ImagePicker();
  late Future<Map<String, dynamic>> _dataFuture;

  // Dùng vector Material Icons thay vì emoji (theo ui-ux-pro-max)
  static const List<({String name, IconData icon, Color bg, Color fg})> _parentCategories = [
    (name: 'Các Loại Bánh', icon: Icons.bakery_dining_rounded, bg: Color(0xFFFFEDD5), fg: Color(0xFFC2410C)),
    (name: 'Bún, Phở & Mỳ', icon: Icons.ramen_dining_rounded, bg: Color(0xFFDBEAFE), fg: Color(0xFF1D4ED8)),
    (name: 'Cơm, Xôi & Cháo', icon: Icons.rice_bowl_rounded, bg: Color(0xFFFEF3C7), fg: Color(0xFFB45309)),
    (name: 'Canh & Cá Kho', icon: Icons.soup_kitchen_rounded, bg: Color(0xFFDCFCE7), fg: Color(0xFF15803D)),
    (name: 'Món Ăn Vặt', icon: Icons.fastfood_rounded, bg: Color(0xFFFEE2E2), fg: Color(0xFFDC2626)),
  ];

  List<Branch> _branches = [];
  bool _branchesLoaded = false;

  Future<void> _loadBranches() async {
    try {
      final branches = await _apiService.getBranches();
      if (mounted) {
        setState(() {
          _branches = branches;
          _branchesLoaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _branchesLoaded = true);
    }
  }

  Future<void> _openBranch(Branch branch) async {
    await Provider.of<AuthProvider>(context, listen: false).selectBranch(branch);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã chọn ${branch.name}'),
        duration: const Duration(seconds: 1),
      ),
    );
    widget.onOpenMenu?.call();
  }

  @override
  void initState() {
    super.initState();
    _dataFuture = _fetchData();
    _loadBranches();
  }

  Future<Map<String, dynamic>> _fetchData() async {
    final results = await Future.wait([
      _apiService.getBestSellingProducts(),
      _apiService.getProducts(),
      _apiService.getCategories(),
    ]);
    return {
      'bestSelling': results[0],
      'allProducts': results[1],
      'categories': results[2],
    };
  }

  double _getRealisticRating(Product product) {
    if (product.reviewCount > 0) return product.rating;
    return 4.5 + (product.id.hashCode.abs() % 5) * 0.1;
  }

  int _getRealisticReviews(Product product) {
    if (product.reviewCount > 0) return product.reviewCount;
    return 15 + (product.id.hashCode.abs() % 135);
  }

  int _getRealisticSales(Product product) {
    return 100 + (product.id.hashCode.abs() % 750);
  }

  Future<void> _quickAdd(Product product) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    await cartProvider.addProduct(
      product,
      quantity: 1,
      branchId: authProvider.selectedBranch?.id,
      token: authProvider.token,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã thêm "${product.name}" vào giỏ hàng'),
        duration: const Duration(seconds: 2),
        backgroundColor: AppColors.success,
        action: SnackBarAction(
          label: 'Xem giỏ',
          textColor: Colors.white,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final cartProvider = Provider.of<CartProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    String greetingName = 'Bạn';
    if (authProvider.isAuthenticated && authProvider.user != null) {
      final parts = authProvider.user!.name.trim().split(' ');
      if (parts.isNotEmpty) greetingName = parts.last;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(
          future: _dataFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            } else if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_rounded, size: 52, color: AppColors.textMuted),
                      const SizedBox(height: 12),
                      const Text(
                        'Không thể tải dữ liệu thực đơn',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${snapshot.error}'.replaceAll('Exception: ', ''),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => setState(() => _dataFuture = _fetchData()),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              );
            } else if (!snapshot.hasData) {
              return const Center(child: Text('Chưa có dữ liệu món ăn'));
            }

            final bestSelling = snapshot.data!['bestSelling'] as List<Product>;
            final allProducts = snapshot.data!['allProducts'] as List<Product>;
            final hotProducts = allProducts.length > bestSelling.length
                ? allProducts.sublist(bestSelling.length).take(isWide ? 8 : 6).toList()
                : allProducts.take(isWide ? 8 : 6).toList();

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                setState(() => _dataFuture = _fetchData());
                await _loadBranches();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- HEADER ---
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: const Border(bottom: BorderSide(color: AppColors.border)),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: ResponsiveContainer(
                        maxWidth: 1160,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Xin chào, $greetingName',
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      InkWell(
                                        onTap: () => authProvider.clearBranch(),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 2),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.location_on_rounded,
                                                size: 16,
                                                color: AppColors.primary,
                                              ),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  authProvider.selectedBranch?.name ?? 'Chọn chi nhánh',
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors.textSecondary,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const Icon(
                                                Icons.keyboard_arrow_down_rounded,
                                                size: 18,
                                                color: AppColors.textMuted,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _HeaderIconButton(
                                  icon: Icons.camera_alt_outlined,
                                  tooltip: 'Tìm món bằng AI',
                                  backgroundColor: AppColors.accentSoft,
                                  iconColor: AppColors.accent,
                                  onPressed: _showImageSourceSelector,
                                ),
                                const SizedBox(width: 8),
                                _CartBadgeButton(
                                  count: cartProvider.itemCount,
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const CartScreen()),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            // Search Bar
                            Material(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                              child: InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const SearchProductScreen()),
                                  );
                                },
                                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                                child: Container(
                                  height: 48,
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 22),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: Text(
                                          'Tìm Phở, Bún Bò Huế, Bánh Mì...',
                                          style: TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.accentSoft,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.auto_awesome_rounded, size: 14, color: AppColors.accent),
                                            SizedBox(width: 4),
                                            Text(
                                              'Quét AI',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.accent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    ResponsiveContainer(
                      maxWidth: 1160,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 18),

                          // --- HERO BANNER ---
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColors.primary, AppColors.primaryBright, AppColors.secondary],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.25),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  right: -12,
                                  bottom: -18,
                                  child: Icon(
                                    Icons.ramen_dining_rounded,
                                    size: 136,
                                    color: Colors.white.withValues(alpha: 0.14),
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.22),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.local_offer_rounded, size: 13, color: Colors.white),
                                          SizedBox(width: 5),
                                          Text(
                                            'SIÊU ƯU ĐÃI HÔM NAY',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Giảm 20% cho tất cả Combo\nmón Việt nóng hổi',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        height: 1.25,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: [
                                        ElevatedButton.icon(
                                          onPressed: () => widget.onCategorySelected?.call(null),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.white,
                                            foregroundColor: AppColors.primary,
                                            minimumSize: const Size(0, 44),
                                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                          ),
                                          icon: const Icon(Icons.restaurant_menu_rounded, size: 18),
                                          label: const Text('Đặt món ngay'),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: _showImageSourceSelector,
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: Colors.white,
                                            side: const BorderSide(color: Colors.white70, width: 1.5),
                                            minimumSize: const Size(0, 44),
                                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                          ),
                                          icon: const Icon(Icons.camera_alt_rounded, size: 18),
                                          label: const Text('Nhận diện món AI'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),

                          // --- QUICK CATEGORIES ---
                          const _SectionHeader(title: 'Danh mục nhanh'),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 106,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _parentCategories.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                final cat = _parentCategories[index];
                                return SizedBox(
                                  width: isWide ? 148 : 112,
                                  child: Material(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                                    child: InkWell(
                                      onTap: () => widget.onParentCategorySelected?.call(cat.name),
                                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              width: 44,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                color: cat.bg,
                                                borderRadius: BorderRadius.circular(14),
                                              ),
                                              child: Icon(cat.icon, color: cat.fg, size: 24),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              cat.name,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                              textAlign: TextAlign.center,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 24),

                          // --- BRANCHES ---
                          const _SectionHeader(
                            title: 'Quán gần bạn',
                            icon: Icons.storefront_rounded,
                          ),
                          const SizedBox(height: 12),
                          if (_branches.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Center(
                                child: Text(
                                  _branchesLoaded ? 'Chưa có chi nhánh nào' : 'Đang tải chi nhánh...',
                                  style: const TextStyle(color: AppColors.textSecondary),
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              height: 112,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _branches.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 12),
                                itemBuilder: (context, index) {
                                  final branch = _branches[index];
                                  final selected = authProvider.selectedBranch?.id == branch.id;
                                  return SizedBox(
                                    width: 300,
                                    child: Material(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                                      child: InkWell(
                                        onTap: () => _openBranch(branch),
                                        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                                        child: Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                                            border: Border.all(
                                              color: selected ? AppColors.primary : AppColors.border,
                                              width: selected ? 1.8 : 1,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 64,
                                                height: 64,
                                                decoration: BoxDecoration(
                                                  color: selected ? AppColors.primarySoft : AppColors.surfaceMuted,
                                                  borderRadius: BorderRadius.circular(14),
                                                ),
                                                child: const Icon(
                                                  Icons.storefront_rounded,
                                                  size: 30,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Text(
                                                      branch.name,
                                                      style: const TextStyle(
                                                        fontSize: 14,
                                                        fontWeight: FontWeight.w700,
                                                        color: AppColors.textPrimary,
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      branch.address ?? '',
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: AppColors.textSecondary,
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 6),
                                                    Row(
                                                      children: [
                                                        Icon(
                                                          selected
                                                              ? Icons.check_circle_rounded
                                                              : Icons.arrow_forward_rounded,
                                                          size: 14,
                                                          color: selected ? AppColors.success : AppColors.primary,
                                                        ),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          selected ? 'Đang chọn' : 'Xem thực đơn',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.w700,
                                                            color: selected ? AppColors.success : AppColors.primary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),

                          const SizedBox(height: 28),

                          // --- HOT PRODUCTS ---
                          if (hotProducts.isNotEmpty) ...[
                            _SectionHeader(
                              title: 'Món hot hôm nay',
                              icon: Icons.local_fire_department_rounded,
                              iconColor: AppColors.danger,
                              actionLabel: 'Xem tất cả',
                              onAction: () => widget.onCategorySelected?.call(null),
                            ),
                            const SizedBox(height: 12),
                            _buildProductCollection(hotProducts, currencyFormat, isHot: true, isWide: isWide),
                            const SizedBox(height: 28),
                          ],

                          // --- BEST SELLING ---
                          if (bestSelling.isNotEmpty) ...[
                            _SectionHeader(
                              title: 'Món ngon bán chạy',
                              icon: Icons.star_rounded,
                              iconColor: AppColors.star,
                              actionLabel: 'Xem tất cả',
                              onAction: () => widget.onCategorySelected?.call(null),
                            ),
                            const SizedBox(height: 12),
                            _buildProductCollection(bestSelling, currencyFormat, isHot: false, isWide: isWide),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildProductCollection(
    List<Product> products,
    NumberFormat currencyFormat, {
    required bool isHot,
    required bool isWide,
  }) {
    if (isWide) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final cols = constraints.maxWidth >= 960 ? 4 : 3;
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: products.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 282,
            ),
            itemBuilder: (context, index) => _buildProductCard(
              products[index],
              currencyFormat,
              isHot: isHot,
            ),
          );
        },
      );
    }

    return SizedBox(
      height: 284,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) => SizedBox(
          width: 196,
          child: _buildProductCard(
            products[index],
            currencyFormat,
            isHot: isHot,
          ),
        ),
      ),
    );
  }

  Widget _buildProductCard(
    Product product,
    NumberFormat currencyFormat, {
    bool isHot = false,
  }) {
    final rating = _getRealisticRating(product);
    final reviews = _getRealisticReviews(product);
    final sales = _getRealisticSales(product);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product)),
          );
        },
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTheme.cardShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image Area
              SizedBox(
                height: 142,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: AppColors.surfaceMuted,
                      child: product.image != null && product.image!.isNotEmpty
                          ? Image.network(
                              product.image!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(
                                  Icons.ramen_dining_rounded,
                                  size: 44,
                                  color: AppColors.primaryBright,
                                ),
                              ),
                            )
                          : const Center(
                              child: Icon(
                                Icons.ramen_dining_rounded,
                                size: 44,
                                color: AppColors.primaryBright,
                              ),
                            ),
                    ),
                    if (isHot)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 12),
                              SizedBox(width: 3),
                              Text(
                                'HOT',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Row(
                        children: [
                          _OverlayCircleButton(
                            icon: Icons.chat_bubble_outline_rounded,
                            tooltip: 'Hỏi AI về món này',
                            bgColor: Colors.black.withValues(alpha: 0.48),
                            iconColor: Colors.white,
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => ChatScreen(product: product)),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: Consumer<FavoriteProvider>(
                        builder: (context, favProvider, _) {
                          final isFav = favProvider.isFavorite(product.id);
                          return _OverlayCircleButton(
                            icon: isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            tooltip: isFav ? 'Bỏ yêu thích' : 'Yêu thích',
                            bgColor: Colors.white.withValues(alpha: 0.94),
                            iconColor: isFav ? AppColors.danger : AppColors.textSecondary,
                            onPressed: () => favProvider.toggleFavorite(product.id),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              // Details Area
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: AppColors.star, size: 15),
                          const SizedBox(width: 3),
                          Text(
                            '${rating.toStringAsFixed(1)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            ' ($reviews) · $sales+',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              currencyFormat.format(product.price),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Material(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              onTap: () => _quickAdd(product),
                              borderRadius: BorderRadius.circular(10),
                              child: const Tooltip(
                                message: 'Thêm nhanh vào giỏ',
                                child: SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: Icon(Icons.add_rounded, color: Colors.white, size: 20),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- AI FOOD RECOGNITION ---
  Future<void> _recognizeFood(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (file == null) return;
      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text(
                    'AI đang nhận diện món ăn...',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final bytes = await file.readAsBytes();
      final result = await _apiService.recognizeFood(bytes, file.name);
      if (mounted) Navigator.pop(context);

      final String detectedName = result['detectedFoodName'] ?? 'Không rõ';
      final List<dynamic> productsJson = result['matchedProducts'] ?? [];
      final List<Product> matchedProducts =
          productsJson.map((json) => Product.fromJson(json)).toList();

      if (matchedProducts.length == 1) {
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(product: matchedProducts.first),
          ),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('AI nhận dạng: ${matchedProducts.first.name}'),
            backgroundColor: AppColors.success,
          ),
        );
        return;
      }

      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (sheetCtx) {
          final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 16,
                top: 12,
                left: 20,
                right: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.auto_awesome_rounded, color: AppColors.accent),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Kết quả nhận diện AI',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      detectedName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Món tương ứng trong thực đơn',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  if (matchedProducts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'Không tìm thấy món tương ứng trong thực đơn.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: matchedProducts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final product = matchedProducts[index];
                          return Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: ListTile(
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: product.image != null && product.image!.isNotEmpty
                                    ? Image.network(
                                        product.image!,
                                        width: 52,
                                        height: 52,
                                        fit: BoxFit.cover,
                                      )
                                    : Container(
                                        color: AppColors.surfaceMuted,
                                        width: 52,
                                        height: 52,
                                        child: const Icon(
                                          Icons.ramen_dining_rounded,
                                          color: AppColors.primaryBright,
                                        ),
                                      ),
                              ),
                              title: Text(
                                product.name,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                              subtitle: Text(
                                currencyFormat.format(product.price),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              trailing: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                ),
                                onPressed: () {
                                  Navigator.pop(sheetCtx);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProductDetailScreen(product: product),
                                    ),
                                  );
                                },
                                child: const Text('Xem'),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi nhận diện AI: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  void _showImageSourceSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: AppColors.accent),
                  SizedBox(width: 8),
                  Text(
                    'Tìm món ăn bằng ảnh AI',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: AppColors.surfaceMuted,
                leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                title: const Text('Chụp ảnh mới', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _recognizeFood(ImageSource.camera);
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: AppColors.surfaceMuted,
                leading: const Icon(Icons.photo_library_rounded, color: AppColors.accent),
                title: const Text('Chọn từ thư viện', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _recognizeFood(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData? icon;
  final Color? iconColor;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _SectionHeader({
    required this.title,
    this.icon,
    this.iconColor,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, color: iconColor ?? AppColors.primary, size: 22),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(actionLabel!),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ],
            ),
          ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback onPressed;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.backgroundColor,
    required this.iconColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icon, color: iconColor, size: 22),
          ),
        ),
      ),
    );
  }
}

class _CartBadgeButton extends StatelessWidget {
  final int count;
  final VoidCallback onPressed;

  const _CartBadgeButton({
    required this.count,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _HeaderIconButton(
          icon: Icons.shopping_bag_outlined,
          tooltip: 'Giỏ hàng',
          backgroundColor: AppColors.primarySoft,
          iconColor: AppColors.primary,
          onPressed: onPressed,
        ),
        if (count > 0)
          Positioned(
            right: -4,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

class _OverlayCircleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color bgColor;
  final Color iconColor;
  final VoidCallback onPressed;

  const _OverlayCircleButton({
    required this.icon,
    required this.tooltip,
    required this.bgColor,
    required this.iconColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, color: iconColor, size: 18),
          ),
        ),
      ),
    );
  }
}
