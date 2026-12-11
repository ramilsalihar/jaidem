import 'package:auto_route/auto_route.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:jaidem/core/data/models/jaidem/person_model.dart';
import 'package:jaidem/core/utils/constants/app_constants.dart';
import 'package:jaidem/features/app/presentation/pages/bottom_bar_page.dart';
import 'package:jaidem/features/app/presentation/pages/splash_screen.dart';
import 'package:jaidem/features/auth/presentation/pages/login_page.dart';
import 'package:jaidem/features/events/domain/entities/event_entity.dart';
import 'package:jaidem/features/events/presentation/pages/event_detail_page.dart';
import 'package:jaidem/features/goals/data/models/goal_indicator_model.dart';
import 'package:jaidem/features/goals/data/models/goal_model.dart';
import 'package:jaidem/features/goals/data/models/goal_task_model.dart';
import 'package:jaidem/features/goals/presentation/pages/add_goal_page.dart';
import 'package:jaidem/features/goals/presentation/pages/add_indicator_page.dart';
import 'package:jaidem/features/goals/presentation/pages/add_task_page.dart';
import 'package:jaidem/features/goals/presentation/pages/goals_page.dart';
import 'package:jaidem/features/jaidems/presentation/pages/advisors_page.dart';
import 'package:jaidem/features/jaidems/presentation/pages/jaidem_detail_page.dart';
import 'package:jaidem/features/menu/presentation/pages/change_password_page.dart';
import 'package:jaidem/features/menu/presentation/pages/chats/chat_list_page.dart';
import 'package:jaidem/features/menu/presentation/pages/chats/chat_page.dart';
import 'package:jaidem/features/menu/presentation/pages/files_page.dart';
import 'package:jaidem/features/menu/presentation/pages/pdf_viewer_page.dart';
import 'package:jaidem/features/profile/presentation/pages/profile_edit_form_page.dart';
import 'package:jaidem/features/profile/presentation/pages/profile_page.dart';
import 'package:jaidem/features/training/data/models/training_model.dart';
import 'package:jaidem/features/training/presentation/pages/trainings_page.dart';
import 'package:jaidem/features/training/presentation/pages/training_detail_page.dart';
import 'package:jaidem/features/forum/presentation/pages/forum_detail_page.dart';
import 'package:jaidem/features/opros/presentation/pages/opros_survey_page.dart';
import 'package:jaidem/features/stories/data/models/story_model.dart';
import 'package:jaidem/features/stories/presentation/pages/story_viewer_page.dart';

part 'package:jaidem/core/routes/app_router.gr.dart';

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
        AutoRoute(
          page: SplashRoute.page,
          path: '/',
        ),
        CustomRoute(
          page: LoginRoute.page,
          path: '/login',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),
        CustomRoute(
          page: BottomBarRoute.page,
          path: '/main',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),

        // profile
        CustomRoute(
          page: ProfileEditFormRoute.page,
          path: '/profile/edit',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),
        CustomRoute(
          page: ChangePasswordRoute.page,
          path: '/change-password',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),
        CustomRoute(
          page: ChatListRoute.page,
          path: '/chats',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),
        CustomRoute(
          page: ChatRoute.page,
          path: '/personal-chat',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),

        // goals
        CustomRoute(
          page: GoalsRoute.page,
          path: '/goals',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),
        CustomRoute(
          page: AddGoalRoute.page,
          path: '/add-goal',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),
        CustomRoute(
          page: AddTaskRoute.page,
          path: '/add-task',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),

        CustomRoute(
          page: AddIndicatorRoute.page,
          path: '/add-indicator',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),

        // advisors
        CustomRoute(
          page: AdvisorsRoute.page,
          path: '/advisors',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),

        // jaidem detail (other user's profile)
        CustomRoute(
          page: JaidemDetailRoute.page,
          path: '/jaidem-detail',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),

        if (AppConstants.storiesEnabled)
          CustomRoute(
            page: StoryViewerRoute.page,
            path: '/stories',
            transitionsBuilder: TransitionsBuilders.fadeIn,
            duration: const Duration(milliseconds: 300),
          ),

        CustomRoute(
          page: FilesRoute.page,
          path: '/files',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),
        CustomRoute(
          page: PdfViewerRoute.page,
          path: '/pdf-viewer',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),

        // events
        CustomRoute(
          page: EventDetailRoute.page,
          path: '/event-detail',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),

        // trainings
        CustomRoute(
          page: TrainingsRoute.page,
          path: '/trainings',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),
        CustomRoute(
          page: TrainingDetailRoute.page,
          path: '/training-detail',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),

        // opros survey
        CustomRoute(
          page: OprosSurveyRoute.page,
          path: '/opros-survey',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),

        // forum deep link
        CustomRoute(
          page: ForumDetailRoute.page,
          path: '/forum/:id',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 300),
        ),
      ];
}
