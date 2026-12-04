/// Coffee Shop Design System.
///
/// Importe apenas este arquivo: `import 'package:design_system/design_system.dart';`
library;

// Foundations (tokens + tema)
export 'src/foundations/app_color_tokens.dart';
export 'src/foundations/app_colors.dart';
export 'src/foundations/app_scene_colors.dart';
export 'src/foundations/app_spacing.dart';
export 'src/foundations/app_theme.dart';
export 'src/foundations/app_typography.dart';

// Primitivas (peças visuais simples, sem ViewModel)
export 'src/primitives/coffee_art.dart';
export 'src/primitives/product_image.dart';
export 'src/primitives/rating_label.dart';
export 'src/primitives/section_title.dart';

// Ilustrações (onda 3: grão da escala e saco de grãos)
export 'src/illustrations/bean_bag_art.dart';
export 'src/illustrations/bean_glyph.dart';
export 'src/illustrations/profile_mug_painter.dart';

// Animações de estado (spec 003): linha do tempo, ids, registro e o widget que toca
export 'src/animations/animation_timeline.dart';
export 'src/animations/state_animation_id.dart';
export 'src/animations/state_animation_registry.dart';
export 'src/animations/state_animation_view.dart';

// Componentes (Component / ViewModel / Factory)
export 'src/components/action_button/action_button_component.dart';
export 'src/components/action_button/action_button_factory.dart';
export 'src/components/action_button/action_button_view_model.dart';
export 'src/components/action_tile/action_tile_component.dart';
export 'src/components/action_tile/action_tile_factory.dart';
export 'src/components/action_tile/action_tile_view_model.dart';
export 'src/components/stat_tile/stat_tile_component.dart';
export 'src/components/stat_tile/stat_tile_factory.dart';
export 'src/components/stat_tile/stat_tile_view_model.dart';
export 'src/components/admin_menu_tile/admin_menu_tile_component.dart';
export 'src/components/admin_menu_tile/admin_menu_tile_factory.dart';
export 'src/components/admin_menu_tile/admin_menu_tile_view_model.dart';
export 'src/components/audit_entry_tile/audit_entry_tile_component.dart';
export 'src/components/audit_entry_tile/audit_entry_tile_factory.dart';
export 'src/components/audit_entry_tile/audit_entry_tile_view_model.dart';
export 'src/components/admin_product_tile/admin_product_tile_component.dart';
export 'src/components/admin_product_tile/admin_product_tile_factory.dart';
export 'src/components/admin_product_tile/admin_product_tile_view_model.dart';
export 'src/components/price_cost_row/price_cost_row_component.dart';
export 'src/components/price_cost_row/price_cost_row_factory.dart';
export 'src/components/price_cost_row/price_cost_row_view_model.dart';
export 'src/components/review_queue_tile/review_queue_tile_component.dart';
export 'src/components/review_queue_tile/review_queue_tile_factory.dart';
export 'src/components/review_queue_tile/review_queue_tile_view_model.dart';
export 'src/components/compatibility_picker/compatibility_picker_component.dart';
export 'src/components/compatibility_picker/compatibility_picker_factory.dart';
export 'src/components/compatibility_picker/compatibility_picker_view_model.dart';
export 'src/components/status_badge/status_badge.dart';
export 'src/components/user_row_tile/user_row_tile.dart';
export 'src/components/rating_moderation_tile/rating_moderation_tile.dart';
export 'src/components/money_summary_card/money_summary_card.dart';
export 'src/components/bar_chart/bar_chart.dart';
export 'src/components/ranking_list/ranking_list.dart';
export 'src/components/health_row/health_row.dart';
export 'src/components/big_action_button/big_action_button.dart';
export 'src/components/delivery_card/delivery_card.dart';
export 'src/components/outcome_sheet/outcome_sheet.dart';
export 'src/components/chat_bubble/chat_bubble.dart';
export 'src/components/chat_composer/chat_composer.dart';
export 'src/components/quick_replies/quick_replies.dart';
export 'src/sound/app_sounds.dart';
export 'src/sound/sound_zone.dart';
export 'src/sound/sound_catalog.dart';
export 'src/transitions/app_transitions.dart';
export 'src/components/avatar/avatar_component.dart';
export 'src/components/avatar/avatar_factory.dart';
export 'src/components/avatar/avatar_view_model.dart';
export 'src/components/password_rules/password_rules_component.dart';
export 'src/components/password_rules/password_rules_factory.dart';
export 'src/components/password_rules/password_rules_view_model.dart';
export 'src/components/provider_button/provider_button_component.dart';
export 'src/components/provider_button/provider_button_factory.dart';
export 'src/components/provider_button/provider_button_view_model.dart';
export 'src/components/code_input/code_input_component.dart';
export 'src/components/code_input/code_input_factory.dart';
export 'src/components/code_input/code_input_view_model.dart';
export 'src/components/study_footer/study_footer_component.dart';
export 'src/components/study_footer/study_footer_factory.dart';
export 'src/components/study_footer/study_footer_view_model.dart';
export 'src/components/app_message/app_message.dart';
export 'src/components/bottom_nav_bar/bottom_nav_bar_component.dart';
export 'src/components/bottom_nav_bar/bottom_nav_bar_factory.dart';
export 'src/components/bottom_nav_bar/bottom_nav_bar_view_model.dart';
export 'src/components/cart_item_tile/cart_item_tile_component.dart';
export 'src/components/cart_item_tile/cart_item_tile_factory.dart';
export 'src/components/cart_item_tile/cart_item_tile_view_model.dart';
export 'src/components/card_preview/card_preview_component.dart';
export 'src/components/card_preview/card_preview_factory.dart';
export 'src/components/card_preview/card_preview_view_model.dart';
export 'src/components/coupon_sheet/coupon_sheet_component.dart';
export 'src/components/coupon_sheet/coupon_sheet_factory.dart';
export 'src/components/coupon_sheet/coupon_sheet_view_model.dart';
export 'src/components/coupon_tile/coupon_tile_component.dart';
export 'src/components/coupon_tile/coupon_tile_factory.dart';
export 'src/components/coupon_tile/coupon_tile_view_model.dart';
export 'src/components/extra_stepper_row/extra_stepper_row_component.dart';
export 'src/components/extra_stepper_row/extra_stepper_row_factory.dart';
export 'src/components/extra_stepper_row/extra_stepper_row_view_model.dart';
export 'src/components/category_tabs/category_tabs_component.dart';
export 'src/components/category_tabs/category_tabs_factory.dart';
export 'src/components/category_tabs/category_tabs_view_model.dart';
export 'src/components/coffee_pass/coffee_pass_component.dart';
export 'src/components/coffee_pass/coffee_pass_factory.dart';
export 'src/components/coffee_pass/coffee_pass_view_model.dart';
export 'src/components/feature_badge/feature_badge_component.dart';
export 'src/components/feature_badge/feature_badge_factory.dart';
export 'src/components/feature_badge/feature_badge_view_model.dart';
export 'src/components/cart_panel/cart_panel_component.dart';
export 'src/components/cart_panel/cart_panel_factory.dart';
export 'src/components/cart_panel/cart_panel_view_model.dart';
export 'src/components/payment_method_tile/payment_method_tile_component.dart';
export 'src/components/payment_method_tile/payment_method_tile_factory.dart';
export 'src/components/payment_method_tile/payment_method_tile_view_model.dart';
export 'src/components/pix_qr_code/pix_qr_code_component.dart';
export 'src/components/pix_qr_code/pix_qr_code_factory.dart';
export 'src/components/pix_qr_code/pix_qr_code_view_model.dart';
export 'src/components/payment_result/payment_result_component.dart';
export 'src/components/payment_result/payment_result_factory.dart';
export 'src/components/payment_result/payment_result_view_model.dart';
export 'src/components/product_card/product_card_component.dart';
export 'src/components/product_card/product_card_factory.dart';
export 'src/components/product_card/product_card_view_model.dart';
export 'src/components/promo_banner/promo_banner_component.dart';
export 'src/components/promo_banner/promo_banner_factory.dart';
export 'src/components/promo_banner/promo_banner_view_model.dart';
export 'src/components/promotion_card/promotion_card_component.dart';
export 'src/components/promotion_card/promotion_card_factory.dart';
export 'src/components/promotion_card/promotion_card_view_model.dart';
export 'src/components/quantity_stepper/quantity_stepper_component.dart';
export 'src/components/quantity_stepper/quantity_stepper_factory.dart';
export 'src/components/quantity_stepper/quantity_stepper_view_model.dart';
export 'src/components/segmented_control/segmented_control_component.dart';
export 'src/components/segmented_control/segmented_control_factory.dart';
export 'src/components/segmented_control/segmented_control_view_model.dart';
export 'src/components/selectable_chip/selectable_chip_component.dart';
export 'src/components/selectable_chip/selectable_chip_factory.dart';
export 'src/components/selectable_chip/selectable_chip_view_model.dart';
export 'src/components/state_view/state_view_component.dart';
export 'src/components/state_view/state_view_factory.dart';
export 'src/components/state_view/state_view_view_model.dart';
export 'src/components/status_card/status_card_component.dart';
export 'src/components/status_card/status_card_factory.dart';
export 'src/components/status_card/status_card_view_model.dart';
export 'src/components/step_progress/step_progress_component.dart';
export 'src/components/step_progress/step_progress_factory.dart';
export 'src/components/step_progress/step_progress_view_model.dart';
export 'src/components/summary_row/summary_row_component.dart';
export 'src/components/summary_row/summary_row_factory.dart';
export 'src/components/summary_row/summary_row_view_model.dart';
export 'src/components/text_field/app_text_field_component.dart';
export 'src/components/text_field/app_text_field_factory.dart';
export 'src/components/text_field/app_text_field_view_model.dart';
export 'src/components/top_bar/top_bar_component.dart';
export 'src/components/top_bar/top_bar_factory.dart';
export 'src/components/top_bar/top_bar_view_model.dart';

// Onda 3 (006 e 031)
export 'src/components/bean_card/bean_card_component.dart';
export 'src/components/bean_card/bean_card_factory.dart';
export 'src/components/bean_card/bean_card_view_model.dart';
export 'src/components/bean_scale/bean_scale_component.dart';
export 'src/components/bean_scale/bean_scale_factory.dart';
export 'src/components/bean_scale/bean_scale_view_model.dart';
export 'src/components/product_list_tile/product_list_tile_component.dart';
export 'src/components/product_list_tile/product_list_tile_factory.dart';
export 'src/components/product_list_tile/product_list_tile_view_model.dart';
export 'src/components/rating_summary/rating_summary_component.dart';
export 'src/components/rating_summary/rating_summary_factory.dart';
export 'src/components/rating_summary/rating_summary_view_model.dart';
export 'src/components/recommendation_dialog/recommendation_dialog_component.dart';
export 'src/components/recommendation_dialog/recommendation_dialog_factory.dart';
export 'src/components/recommendation_dialog/recommendation_dialog_view_model.dart';
export 'src/components/review_tile/review_tile_component.dart';
export 'src/components/review_tile/review_tile_factory.dart';
export 'src/components/review_tile/review_tile_view_model.dart';
export 'src/components/rating_form/rating_form_component.dart';
export 'src/components/rating_form/rating_form_factory.dart';
export 'src/components/rating_form/rating_form_view_model.dart';
export 'src/components/search_bar/search_bar_component.dart';
export 'src/components/search_bar/search_bar_factory.dart';
export 'src/components/search_bar/search_bar_view_model.dart';
export 'src/components/search_history_list/search_history_list_component.dart';
export 'src/components/search_history_list/search_history_list_factory.dart';
export 'src/components/search_history_list/search_history_list_view_model.dart';
export 'src/components/rating_summary/star_row.dart';

// Onda 5 (008): mapa simplificado (plano B) e resumo do mapa
export 'src/components/map_summary/map_summary_component.dart';
export 'src/components/map_summary/map_summary_factory.dart';
export 'src/components/map_summary/map_summary_view_model.dart';
export 'src/components/simple_map/simple_map_component.dart';
export 'src/components/simple_map/simple_map_factory.dart';
export 'src/components/simple_map/simple_map_view_model.dart';

// Onda 5 (016): barras do pedido e item do pedido
export 'src/components/order_item_tile/order_item_tile_component.dart';
export 'src/components/order_item_tile/order_item_tile_factory.dart';
export 'src/components/order_item_tile/order_item_tile_view_model.dart';
export 'src/components/progress_steps/progress_steps_component.dart';
export 'src/components/progress_steps/progress_steps_factory.dart';
export 'src/components/progress_steps/progress_steps_view_model.dart';

// Onda 5 (017): tela do pedido cancelado
export 'src/components/order_cancelled/order_cancelled_component.dart';
export 'src/components/order_cancelled/order_cancelled_factory.dart';
export 'src/components/order_cancelled/order_cancelled_view_model.dart';

// Onda 5 (020): notificações
export 'src/components/notification_tile/notification_tile_component.dart';
export 'src/components/notification_tile/notification_tile_factory.dart';
export 'src/components/notification_tile/notification_tile_view_model.dart';
export 'src/components/profile_mug/profile_mug_component.dart';
export 'src/components/profile_mug/profile_mug_factory.dart';
export 'src/components/profile_mug/profile_mug_view_model.dart';
export 'src/components/order_history_tile/order_history_tile_component.dart';
export 'src/components/order_history_tile/order_history_tile_factory.dart';
export 'src/components/order_history_tile/order_history_tile_view_model.dart';
export 'src/components/shortcut_row/shortcut_row_component.dart';
export 'src/components/shortcut_row/shortcut_row_factory.dart';
export 'src/components/shortcut_row/shortcut_row_view_model.dart';
export 'src/components/saved_card_tile/saved_card_tile_component.dart';
export 'src/components/saved_card_tile/saved_card_tile_factory.dart';
export 'src/components/saved_card_tile/saved_card_tile_view_model.dart';
export 'src/components/notification_banner/notification_banner_component.dart';
export 'src/components/notification_banner/notification_banner_factory.dart';
export 'src/components/notification_banner/notification_banner_view_model.dart';
