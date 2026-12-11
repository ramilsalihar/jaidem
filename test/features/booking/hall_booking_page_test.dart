import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jaidem/core/data/injection.dart';
import 'package:jaidem/core/localization/app_localizations.dart';
import 'package:jaidem/features/booking/data/hall_booking_service.dart';
import 'package:jaidem/features/booking/presentation/hall_booking_page.dart';
import 'package:jaidem/features/profile/domain/repositories/profile_repository.dart';
import 'package:jaidem/features/profile/domain/usecases/get_profile_usecase.dart';
import 'package:jaidem/features/profile/domain/usecases/update_profile_usecase.dart';
import 'package:jaidem/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _UnusedProfileRepository extends Fake implements ProfileRepository {}

class _BookingService extends HallBookingService {
  int submitted = 0;
  String? submittedName, submittedPurpose;
  bool failSlots = false;
  @override
  Future<List<BookingHall>> halls() async =>
      [const BookingHall(id: 'office', name: 'Офис')];
  @override
  Future<List<BookingSlot>> slots(String hallId, DateTime date) async {
    if (failSlots) throw Exception('Calendar unavailable');
    return [const BookingSlot(600, 660)];
  }

  @override
  Future<void> submit({
    required String requestId,
    required BookingHall hall,
    required DateTime date,
    required int start,
    required int end,
    required String name,
    required String email,
    required String purpose,
    String group = '',
  }) async {
    expect(start, 660);
    expect(end, 690);
    submitted++;
    submittedName = name;
    submittedPurpose = purpose;
  }
}

void main() {
  Future<void> open(WidgetTester tester, _BookingService service) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'user_fullname': 'Тестовый участник',
      'user_login': 'test@example.com'
    });
    await sl.reset();
    sl.registerSingleton<SharedPreferences>(
        await SharedPreferences.getInstance());
    final repository = _UnusedProfileRepository();
    final cubit = ProfileCubit(
        getProfileUsecase: GetProfileUsecase(profileRepository: repository),
        updateProfileUsecase:
            UpdateProfileUsecase(profileRepository: repository));
    addTearDown(cubit.close);
    addTearDown(sl.reset);
    await tester.pumpWidget(BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: const [Locale('ru')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate
          ],
          home: HallBookingPage(service: service),
        )));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'loads occupancy, submits a request and shows the pending confirmation',
      (tester) async {
    final service = _BookingService();
    await open(tester, service);
    expect(find.text('10:00–11:00'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.calendar_month));
    await tester.pumpAndSettle();
    final calendar = find.byType(CalendarDatePicker);
    final now = bookingNow();
    Navigator.of(tester.element(calendar))
        .pop(DateTime(now.year, now.month, now.day + 2));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('11:00').last);
    await tester.pumpAndSettle();
    final purpose = find.widgetWithText(TextFormField, 'Цель бронирования');
    await tester.ensureVisible(purpose);
    await tester.enterText(purpose, 'Обучение участников');
    final submit = find.widgetWithText(FilledButton, 'Отправить заявку');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(service.submitted, 1);
    expect(service.submittedName, 'Тестовый участник');
    expect(service.submittedPurpose, 'Обучение участников');
    expect(find.text('Заявка отправлена'), findsOneWidget);
    Navigator.of(tester.element(find.byType(AlertDialog))).pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('calendar failure blocks submission until a successful retry',
      (tester) async {
    final service = _BookingService()..failSlots = true;
    await open(tester, service);
    expect(find.text('Не удалось загрузить календарь. Повторите попытку.'),
        findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    service.failSlots = false;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('10:00–11:00'), findsOneWidget);
    expect(service.submitted, 0);
    expect(tester.takeException(), isNull);
  });
}
