import 'package:flutter/material.dart';

class MenuPanel extends StatelessWidget {
  final List<dynamic> visibleProducts;
  final int currentPage;
  final int totalProductsCount;
  final int itemsPerPage = 2;

  const MenuPanel({
    super.key,
    required this.visibleProducts,
    required this.currentPage,
    required this.totalProductsCount,
  });

  @override
  Widget build(BuildContext context) {
    int totalPages = (totalProductsCount / itemsPerPage).ceil();
    if (totalPages == 0) totalPages = 1;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        border: Border(left: BorderSide(color: Colors.grey[900]!, width: 2)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🏷️ Header Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "TODAY'S MENU",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight:
                      FontWeight.w900, // 💡 FIXED: Changed from .black to .w900
                  letterSpacing: 1.5,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.amber.withOpacity(0.3)),
                ),
                child: const Text(
                  "LIVE FEED",
                  style: TextStyle(
                    color: Colors.amber,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Divider(color: Colors.amber.withOpacity(0.3), thickness: 1),
          const SizedBox(height: 20),

          // 🍔 Menu Items Container
          // 🍔 Menu Items Container
          Expanded(
            child: visibleProducts.isEmpty
                ? Center(
                    child: Text(
                      "No items scheduled\nfor this timeframe.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                : ListView.separated(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: visibleProducts.length,
                    separatorBuilder: (context, index) => const SizedBox(
                      height: 10,
                    ), // ⚡ REDUCED: Spacing between cards from 16 to 10
                    itemBuilder: (context, index) {
                      final item = visibleProducts[index];

                      final String titleText = (item.title ?? 'Unnamed Item')
                          .toString()
                          .toUpperCase();
                      final String priceText = (item.price ?? 'Price Pending')
                          .toString();

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12.0,
                          horizontal: 16.0,
                        ), // ⚡ REDUCED: Top/Bottom padding inside cards from 16 to 12
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1A1A),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.grey[850]!,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize
                              .min, // ⚡ ADDED: Keeps the container tightly wrapped around the text
                          children: [
                            Text(
                              titleText,
                              maxLines:
                                  1, // ⚡ OPTIMIZED: Keep titles to a clean single line for signage layout consistency
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize:
                                    15, // ⚡ SLIGHTLY ADJUSTED: Text size for clean readability
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "PRICE",
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  priceText,
                                  style: const TextStyle(
                                    color: Colors.amber,
                                    fontSize: 16, // ⚡ ADJUSTED: Pricing scale
                                    fontWeight: FontWeight.w900,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // 📑 Bottom Pagination Dots Indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(totalPages, (index) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                height: 8,
                width: currentPage == index ? 24 : 8,
                decoration: BoxDecoration(
                  color: currentPage == index ? Colors.amber : Colors.grey[800],
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
