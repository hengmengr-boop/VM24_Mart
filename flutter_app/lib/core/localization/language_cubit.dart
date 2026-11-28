import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum AppLang { khmer, english }

class LanguageCubit extends Cubit<AppLang> {
  LanguageCubit() : super(AppLang.khmer);

  void setLang(AppLang lang) => emit(lang);
  void toggle() => emit(state == AppLang.khmer ? AppLang.english : AppLang.khmer);
}

class L10n {
  static final Map<String, Map<AppLang, String>> _keys = {
    // Navigation
    'nav_home': {AppLang.khmer: 'ទំព័រដើម', AppLang.english: 'Home'},
    'nav_wishlist': {AppLang.khmer: 'ចំណូលចិត្ត', AppLang.english: 'Wishlist'},
    'nav_cart': {AppLang.khmer: 'កន្ត្រក', AppLang.english: 'Cart'},
    'nav_profile': {AppLang.khmer: 'គណនី', AppLang.english: 'Profile'},

    // Home & General Store
    'hello': {AppLang.khmer: 'សួស្តី', AppLang.english: 'Hello'},
    'shopping_subtitle': {
      AppLang.khmer: 'តើថ្ងៃនេះអ្នកចង់ស្វែងរកទំនិញអ្វីដែរ?',
      AppLang.english: 'What are you shopping for today?',
    },
    'search_hint': {
      AppLang.khmer: 'ស្វែងរកទំនិញ អេឡិចត្រូនិក សំលៀកបំពាក់...',
      AppLang.english: 'Search electronics, fashion, goods...',
    },
    'fresh_deals': {
      AppLang.khmer: 'ប្រូម៉ូសិនទំនិញពិសេស',
      AppLang.english: 'HOT DEALS DAILY',
    },
    'find_love': {
      AppLang.khmer: 'ស្វែងរកទំនិញ និងផលិតផលដែលអ្នកស្រឡាញ់។',
      AppLang.english: 'Find products & daily essentials you love.',
    },
    'explore_picks': {
      AppLang.khmer: 'ស្វែងរកទំនិញថ្មីៗពី VM24 Online Mart។',
      AppLang.english: 'Explore new picks from VM24 Online Mart.',
    },
    'shop_category': {
      AppLang.khmer: 'ប្រភេទទំនិញទូទៅ',
      AppLang.english: 'Shop by category',
    },
    'popular_arrivals': {
      AppLang.khmer: 'ទំនិញលក់ដាច់',
      AppLang.english: 'Popular items',
    },
    'new_arrivals': {
      AppLang.khmer: 'ទំនិញទើបមកដល់',
      AppLang.english: 'New arrivals',
    },
    'shop_now': {AppLang.khmer: 'ទិញឥឡូវនេះ', AppLang.english: 'Shop now'},
    'all': {AppLang.khmer: 'ទាំងអស់', AppLang.english: 'All'},
    'featured_pick': {
      AppLang.khmer: 'VM24 • ទំនិញណែនាំពិសេស',
      AppLang.english: 'VM24 • FEATURED PICK',
    },

    // Auth
    'welcome_back': {AppLang.khmer: 'សូមស្វាគមន៍មកកាន់ VM24 Online Mart', AppLang.english: 'Welcome to VM24 Online Mart'},
    'signin_sub': {AppLang.khmer: 'ចូលប្រើប្រាស់ដើម្បីបន្តការទិញទំនិញ', AppLang.english: 'Sign in to continue your shopping'},
    'customer_tab': {AppLang.khmer: 'អតិថិជន', AppLang.english: 'Customer'},
    'admin_tab': {AppLang.khmer: 'អ្នកគ្រប់គ្រងហាង', AppLang.english: 'Store Admin'},
    'email_phone': {AppLang.khmer: 'អ៊ីម៉ែល ឬលេខទូរស័ព្ទ', AppLang.english: 'Email or Phone'},
    'admin_email': {AppLang.khmer: 'អ៊ីម៉ែល Admin', AppLang.english: 'Admin Email'},
    'password': {AppLang.khmer: 'ពាក្យសម្ងាត់', AppLang.english: 'Password'},
    'signin_customer': {AppLang.khmer: 'ចូលទិញទំនិញ', AppLang.english: 'Sign in to Store'},
    'signin_admin': {AppLang.khmer: 'ចូលគ្រប់គ្រងហាង', AppLang.english: 'Sign in to Admin Portal'},
    'browse_guest': {AppLang.khmer: 'ចូលមើលហាងជាភ្ញៀវ', AppLang.english: 'Browse Store as Guest'},
    'create_account': {AppLang.khmer: 'ចុះឈ្មោះគណនីថ្មី', AppLang.english: 'Create a new account'},

    // Profile
    'my_profile_title': {AppLang.khmer: 'គណនី', AppLang.english: 'Profile'},
    'profile': {AppLang.khmer: 'ប្រវត្តិរូបខ្ញុំ', AppLang.english: 'My Profile'},
    'orders': {AppLang.khmer: 'ប្រវត្តិការបញ្ជាទិញ', AppLang.english: 'My Orders'},
    'addresses': {
      AppLang.khmer: 'អាសយដ្ឋានដឹកជញ្ជូន',
      AppLang.english: 'Shipping Addresses',
    },
    'settings': {AppLang.khmer: 'ការកំណត់', AppLang.english: 'Settings'},
    'language': {AppLang.khmer: 'ភាសា', AppLang.english: 'Language'},
    'security': {AppLang.khmer: 'សុវត្ថិភាពគណនី', AppLang.english: 'Account Security'},
    'version': {AppLang.khmer: 'ជំនាន់ App', AppLang.english: 'App Version'},
    'signout': {AppLang.khmer: 'ចាកចេញ', AppLang.english: 'Sign out'},
    'active': {AppLang.khmer: 'សកម្ម', AppLang.english: 'Protected'},

    // Cart
    'my_cart': {AppLang.khmer: 'កន្ត្រកទំនិញ', AppLang.english: 'My Cart'},
    'empty_cart': {
      AppLang.khmer: 'កន្ត្រករបស់អ្នកទទេ',
      AppLang.english: 'Your cart is empty',
    },
    'empty_cart_sub': {
      AppLang.khmer: 'សូមជ្រើសរើសទំនិញដែលអ្នកចូលចិត្តចូលក្នុងកន្ត្រក។',
      AppLang.english: 'Browse the store and add items to your cart.',
    },
    'subtotal': {AppLang.khmer: 'សរុបរង', AppLang.english: 'Subtotal'},
    'shipping': {AppLang.khmer: 'សេវាដឹកជញ្ជូន', AppLang.english: 'Shipping'},
    'free': {AppLang.khmer: 'ឥតគិតថ្លៃ', AppLang.english: 'Free'},
    'tax': {AppLang.khmer: 'ពន្ធ', AppLang.english: 'Tax'},
    'total': {AppLang.khmer: 'សរុបទាំងអស់', AppLang.english: 'Total'},
    'proceed_checkout': {
      AppLang.khmer: 'បន្តទៅទូទាត់ប្រាក់',
      AppLang.english: 'Proceed to checkout',
    },
    'clear': {AppLang.khmer: 'សម្អាត', AppLang.english: 'Clear'},

    // Wishlist
    'my_wishlist': {
      AppLang.khmer: 'ទំនិញដែលស្រឡាញ់',
      AppLang.english: 'My Wishlist',
    },
    'empty_wishlist': {
      AppLang.khmer: 'គ្មានទំនិញក្នុងចំណូលចិត្ត',
      AppLang.english: 'Your wishlist is empty',
    },
    'empty_wishlist_sub': {
      AppLang.khmer: 'ចុចរូបបេះដូងលើទំនិញដើម្បីរក្សាទុកទីនេះ។',
      AppLang.english: 'Tap the heart icon on any item to save it here.',
    },
  };

  static String t(BuildContext context, String key) {
    try {
      final lang = context.watch<LanguageCubit>().state;
      return _keys[key]?[lang] ?? key;
    } catch (_) {
      return _keys[key]?[AppLang.khmer] ?? key;
    }
  }
}
