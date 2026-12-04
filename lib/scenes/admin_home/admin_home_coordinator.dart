import 'package:core/core.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../admin_audit/admin_audit_factory.dart';
import '../admin_chats/admin_chats_factory.dart';
import '../admin_dashboard/admin_dashboard_factory.dart';
import '../admin_status/admin_status_factory.dart';
import '../admin_demo/admin_demo_factory.dart';
import '../admin_fees/admin_fees_factory.dart';
import '../admin_menu_items/admin_menu_items_factory.dart';
import '../admin_promotions/admin_promotions_factory.dart';
import '../admin_ratings/admin_ratings_factory.dart';
import '../admin_reviews/admin_reviews_factory.dart';
import '../admin_users/admin_users_factory.dart';
import '../admin_orders/admin_orders_factory.dart';
import '../login/login_factory.dart';

abstract interface class AdminHomeCoordinator {
  void openOrders(AdminOrderFilter filter);
  void openAudit();
  void openDemo();
  void openMenu();
  void openPromotions();
  void openFees();
  void openReviews();
  void openUsers({bool couriers = false});
  void openRatings();
  void openDashboard();
  void openStatus();
  void openChats();
  void loggedOut();
  void accessDenied();
  void sessionExpired();
}

class DefaultAdminHomeCoordinator implements AdminHomeCoordinator {
  @override
  void openOrders(AdminOrderFilter filter) => AppNavigator.push<void>(AdminOrdersFactory.make(filter: filter));

  @override
  void openAudit() => AppNavigator.push<void>(AdminAuditFactory.make());

  @override
  void openDemo() => AppNavigator.push<void>(AdminDemoFactory.make());

  @override
  void openMenu() => AppNavigator.push<void>(AdminMenuItemsFactory.make());

  @override
  void openPromotions() => AppNavigator.push<void>(AdminPromotionsFactory.make());

  @override
  void openFees() => AppNavigator.push<void>(AdminFeesFactory.make());

  @override
  void openReviews() => AppNavigator.push<void>(AdminReviewsFactory.make());

  @override
  void openUsers({bool couriers = false}) => AppNavigator.push<void>(AdminUsersFactory.make(couriers: couriers));

  @override
  void openRatings() => AppNavigator.push<void>(AdminRatingsFactory.make());

  @override
  void openDashboard() => AppNavigator.push<void>(AdminDashboardFactory.make());

  @override
  void openStatus() => AppNavigator.push<void>(AdminStatusFactory.make());

  @override
  void openChats() => AppNavigator.push<void>(AdminChatsFactory.make());

  @override
  void loggedOut() => AppNavigator.resetTo(LoginFactory.make());

  @override
  void accessDenied() => goToLoginAfterAccessDenied();

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
