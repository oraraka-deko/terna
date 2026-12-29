import 'package:flutter/material.dart';
import 'package:terna/models/assets_type.dart';

/// Currency toggle mode in the Gift Shop banner ("Play With")


/// Category tabs in the Gift Shop
enum GiftShopCategory {
  all,
  collections,
  stars,
  craft,
}

/// Sorting options for gifts
enum GiftShopSortBy {
  priceAsc,
  priceDesc,
  popular,
  name,
}

/// View layout mode for the gifts grid
enum GiftShopViewMode {
  grid2,
  grid3,
  list,
}


/// User's inventory state for the gift shop & "My gifts" tab

/// Current active filters applied to the catalog
class GiftShopFilterState {
  final GiftShopCategory category;
  final Currency currency;
  final String searchQuery;
  final String? selectedCollectionId;
  final GiftShopSortBy sortBy;
  final GiftShopViewMode viewMode;

  const GiftShopFilterState({
    this.category = GiftShopCategory.all,
    this.currency =  Currency.stars,
    this.searchQuery = '',
    this.selectedCollectionId,
    this.sortBy = GiftShopSortBy.popular,
    this.viewMode = GiftShopViewMode.grid2,
  });

  GiftShopFilterState copyWith({
    GiftShopCategory? category,
    Currency? currency,
    String? searchQuery,
    String? selectedCollectionId,
    bool clearCollection = false,
    GiftShopSortBy? sortBy,
    GiftShopViewMode? viewMode,
  }) {
    return GiftShopFilterState(
      category: category ?? this.category,
      currency: currency ?? this.currency,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCollectionId: clearCollection
          ? null
          : (selectedCollectionId ?? this.selectedCollectionId),
      sortBy: sortBy ?? this.sortBy,
      viewMode: viewMode ?? this.viewMode,
    );
  }
}

