import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;

import 'core/constants/app_constants.dart';
import 'core/l10n/app_localizations.dart';
import 'core/l10n/locale_cubit.dart';
import 'core/navigation/nav_cubit.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_cubit.dart';
import 'features/auth/data/datasources/local/auth_local_datasource.dart';
import 'features/auth/data/datasources/remote/auth_remote_datasource.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/usecases/login_usecase.dart';
import 'features/auth/domain/usecases/register_usecase.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/register_screen.dart';
import 'features/auth/presentation/screens/user_profile_screen.dart';
import 'features/devices/data/datasources/local/devices_local_datasource.dart';
import 'features/devices/data/datasources/remote/devices_remote_datasource.dart';
import 'features/devices/data/datasources/remote/irrigation_remote_datasource.dart';
import 'features/devices/data/repositories/devices_repository_impl.dart';
import 'features/devices/domain/usecases/get_devices_usecase.dart';
import 'features/devices/presentation/bloc/devices_bloc.dart';
import 'features/devices/presentation/bloc/irrigation_cubit.dart';
import 'features/devices/presentation/cubit/irrigation_settings_cubit.dart';
import 'features/devices/presentation/screens/analysis_screen.dart';
import 'features/devices/presentation/screens/devices_screen.dart';
import 'features/devices/presentation/screens/history_screen.dart';
import 'features/devices/presentation/screens/home_screen.dart';
import 'features/devices/presentation/screens/settings_screen.dart';
import 'features/irrigation_intelligence/data/datasources/remote/recommendation_remote_datasource.dart';
import 'features/irrigation_intelligence/data/datasources/remote/weather_remote_datasource.dart';
import 'features/irrigation_intelligence/data/repositories/recommendation_repository_impl.dart';
import 'features/irrigation_intelligence/data/repositories/weather_repository_impl.dart';
import 'features/irrigation_intelligence/domain/usecases/get_current_weather_for_device_usecase.dart';
import 'features/irrigation_intelligence/presentation/bloc/weather_bloc.dart';
import 'features/irrigation_intelligence/presentation/cubit/recommendation_cubit.dart';
import 'features/assistant/data/datasources/remote/assistant_remote_datasource.dart';
import 'features/devices/data/datasources/remote/species_info_datasource.dart';
import 'features/devices/presentation/cubit/species_info_cubit.dart';
import 'features/assistant/presentation/cubit/assistant_cubit.dart';
import 'features/assistant/presentation/screens/assistant_screen.dart';
import 'features/assistant/presentation/widgets/assistant_bubble.dart';
import 'features/assistant/presentation/widgets/kawaii_cactus.dart';
import 'features/auth/presentation/screens/forgot_password_screen.dart';
import 'features/alerts/data/datasources/remote/alerts_datasource.dart';
import 'features/alerts/presentation/cubit/alerts_cubit.dart';
import 'features/alerts/presentation/screens/alerts_screen.dart';
import 'features/plans/data/datasources/remote/plans_datasource.dart';
import 'features/plans/presentation/cubit/plans_cubit.dart';
import 'features/plans/presentation/screens/plans_screen.dart';
import 'shared/widgets/app_sidebar.dart';

// Controlado por AppConstants.useMockData (--dart-define=USE_MOCK=true).
// Por defecto la app consume la API real del backend.
const bool useMock = AppConstants.useMockData;

void main() {
  runApp(const AquaSaveApp());
}

class AquaSaveApp extends StatelessWidget {
  const AquaSaveApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authRepo = AuthRepositoryImpl(
      localDataSource: AuthLocalDataSourceImpl(),
      remoteDataSource: AuthRemoteDataSourceImpl(),
      useMock: useMock,
    );
    final devicesRepo = DevicesRepositoryImpl(
      localDataSource: DevicesLocalDataSourceImpl(),
      remoteDataSource: DevicesRemoteDataSourceImpl(),
      useMock: useMock,
    );
    final weatherRepo = WeatherRepositoryImpl(
      remoteDataSource: OpenMeteoWeatherRemoteDataSource(client: http.Client()),
    );
    final recommendationRepo = RecommendationRepositoryImpl(
      remoteDataSource: HttpRecommendationRemoteDataSource(
        client: http.Client(),
      ),
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
        BlocProvider<ThemeModeCubit>(create: (_) => ThemeModeCubit()),
        BlocProvider<AuthBloc>(
          create: (_) => AuthBloc(
            loginUseCase: LoginUseCase(authRepo),
            registerUseCase: RegisterUseCase(authRepo),
          )..add(const AppStarted()),
        ),
        BlocProvider<DevicesBloc>(
          create: (_) => DevicesBloc(
            getDevicesUseCase: GetDevicesUseCase(devicesRepo),
            devicesRepository: devicesRepo,
          ),
        ),
        BlocProvider<WeatherBloc>(
          create: (_) => WeatherBloc(
            getCurrentWeatherForDeviceUseCase:
                GetCurrentWeatherForDeviceUseCase(weatherRepo),
          ),
        ),
        BlocProvider<SpeciesInfoCubit>(
          create: (_) => SpeciesInfoCubit(
            remote: HttpSpeciesInfoDataSource(client: http.Client()),
          ),
        ),
        BlocProvider<AssistantCubit>(
          create: (_) => AssistantCubit(
            remote: HttpAssistantRemoteDataSource(client: http.Client()),
          ),
        ),
        BlocProvider<RecommendationCubit>(
          create: (_) => RecommendationCubit(repository: recommendationRepo),
        ),
        BlocProvider<IrrigationCubit>(
          create: (_) => IrrigationCubit(
            remote: useMock ? null : IrrigationRemoteDataSourceImpl(),
          ),
        ),
        BlocProvider<IrrigationSettingsCubit>(
          create: (_) => IrrigationSettingsCubit(),
        ),
        BlocProvider<AlertsCubit>(
          create: (_) => AlertsCubit(
            remote: HttpAlertsDataSource(client: http.Client()),
          ),
        ),
        BlocProvider<PlansCubit>(
          create: (_) => PlansCubit(
            remote: HttpPlansDataSource(client: http.Client()),
          ),
        ),
        BlocProvider<NavCubit>(create: (_) => NavCubit()),
      ],
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) {
          return BlocBuilder<ThemeModeCubit, ThemeMode>(
            builder: (context, themeMode) {
              return MaterialApp(
                title: 'AquaSave',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: themeMode,
                locale: locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                home: const _AppRouter(),
              );
            },
          );
        },
      ),
    );
  }
}

class _AppRouter extends StatefulWidget {
  const _AppRouter();

  @override
  State<_AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<_AppRouter> {
  _AuthScreen _authScreen = _AuthScreen.login;
  _AppScreen _appScreen = _AppScreen.home;
  String? _lastWeatherDeviceKey;

  void _goTo(_AppScreen screen) => setState(() => _appScreen = screen);

  _AppScreen _tabToScreen(AppTab tab) => switch (tab) {
    AppTab.home => _AppScreen.home,
    AppTab.devices => _AppScreen.devices,
    AppTab.assistant => _AppScreen.assistant,
    AppTab.analysis => _AppScreen.analysis,
    AppTab.alerts => _AppScreen.alerts,
    AppTab.history => _AppScreen.history,
    AppTab.plans => _AppScreen.plans,
    AppTab.profile => _AppScreen.profile,
    AppTab.settings => _AppScreen.settings,
  };

  void _onSidebarTap(SidebarItem item) {
    switch (item) {
      case SidebarItem.home:
        _goTo(_AppScreen.home);
      case SidebarItem.devices:
        _goTo(_AppScreen.devices);
      case SidebarItem.assistant:
        _goTo(_AppScreen.assistant);
      case SidebarItem.analysis:
        _goTo(_AppScreen.analysis);
      case SidebarItem.alerts:
        _goTo(_AppScreen.alerts);
      case SidebarItem.history:
        _goTo(_AppScreen.history);
      case SidebarItem.plans:
        _goTo(_AppScreen.plans);
      case SidebarItem.profile:
        _goTo(_AppScreen.profile);
      case SidebarItem.settings:
        _goTo(_AppScreen.settings);
    }
  }

  SidebarItem get _activeSidebarItem => switch (_appScreen) {
    _AppScreen.home => SidebarItem.home,
    _AppScreen.devices => SidebarItem.devices,
    _AppScreen.assistant => SidebarItem.assistant,
    _AppScreen.analysis => SidebarItem.analysis,
    _AppScreen.alerts => SidebarItem.alerts,
    _AppScreen.history => SidebarItem.history,
    _AppScreen.plans => SidebarItem.plans,
    _AppScreen.profile => SidebarItem.profile,
    _AppScreen.settings => SidebarItem.settings,
  };

  Widget get _currentScreen => switch (_appScreen) {
    _AppScreen.home => const HomeScreen(),
    _AppScreen.devices => const DevicesScreen(),
    _AppScreen.assistant => const AssistantScreen(),
    _AppScreen.analysis => const AnalysisScreen(),
    _AppScreen.alerts => const AlertsScreen(),
    _AppScreen.history => const HistoryScreen(),
    _AppScreen.plans => const PlansScreen(),
    _AppScreen.profile => const UserProfileScreen(),
    _AppScreen.settings => const SettingsScreen(),
  };

  void _loadWeatherForActiveDevice(BuildContext context, DevicesState state) {
    if (state is! DevicesLoaded || state.devices.isEmpty) return;

    // Fichas por dispositivo: antes del early return, porque al agregar una
    // planta nueva cambia la lista aunque siga activa la misma. Va por
    // dispositivo y no por especie para que cada "Otra planta" traiga la
    // foto del nombre que escribio el usuario.
    context.read<SpeciesInfoCubit>().loadForPlants();

    final device = state.activeDevice;
    final deviceKey = '${device.id}:${device.location}';
    if (_lastWeatherDeviceKey == deviceKey) return;

    _lastWeatherDeviceKey = deviceKey;
    context.read<WeatherBloc>().add(LoadWeatherForDevice(device));
    // Recomendacion de la planta (riego + cuidados de la especie).
    context.read<RecommendationCubit>().load(device.id);
    // Observa el riego del dispositivo activo (polling): si el riego lo
    // inicia el propio dispositivo o la programacion, la app lo refleja.
    context.read<IrrigationCubit>().watchDevice(device.id);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          setState(() => _appScreen = _AppScreen.home);
        }
        if (state is AuthInitial) {
          // Al cerrar sesion se limpian los dispositivos de la cuenta anterior
          // para que el proximo login los cargue de la API de nuevo.
          context.read<DevicesBloc>().add(const ResetDevices());
          _lastWeatherDeviceKey = null;
          setState(() => _authScreen = _AuthScreen.login);
        }
      },
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, authState) {
          if (authState is AuthCheckingSession) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (authState is! AuthAuthenticated) {
            return switch (_authScreen) {
              _AuthScreen.login => LoginScreen(
                onGoToRegister: () =>
                    setState(() => _authScreen = _AuthScreen.register),
                onLoginSuccess: () {},
                onForgotPassword: () => setState(
                  () => _authScreen = _AuthScreen.forgotPassword,
                ),
              ),
              _AuthScreen.register => RegisterScreen(
                onGoToLogin: () =>
                    setState(() => _authScreen = _AuthScreen.login),
                onRegisterSuccess: () {},
              ),
              _AuthScreen.forgotPassword => ForgotPasswordScreen(
                onBackToLogin: () =>
                    setState(() => _authScreen = _AuthScreen.login),
              ),
            };
          }

          return MultiBlocListener(
            listeners: [
              BlocListener<DevicesBloc, DevicesState>(
                listener: _loadWeatherForActiveDevice,
              ),
              BlocListener<NavCubit, AppTab>(
                listener: (context, tab) => _goTo(_tabToScreen(tab)),
              ),
            ],
            child: LayoutBuilder(
              builder: (context, constraints) {
                final l10n = AppLocalizations.of(context);
                final isWide = constraints.maxWidth >= 800;

                // La burbuja sobra en la propia pantalla del asistente.
                final showBubble = _appScreen != _AppScreen.assistant;

                if (isWide) {
                  return Scaffold(
                    body: Row(
                      children: [
                        AppSidebar(
                          activeItem: _activeSidebarItem,
                          onItemTap: _onSidebarTap,
                        ),
                        Expanded(child: _currentScreen),
                      ],
                    ),
                    floatingActionButton: showBubble
                        ? const AssistantBubble()
                        : null,
                  );
                }

                return Scaffold(
                  body: _currentScreen,
                  floatingActionButton: showBubble
                      ? const AssistantBubble()
                      : null,
                  bottomNavigationBar: NavigationBar(
                    selectedIndex: _appScreen.index,
                    labelBehavior:
                        NavigationDestinationLabelBehavior.onlyShowSelected,
                    onDestinationSelected: (i) => _goTo(_AppScreen.values[i]),
                    destinations: [
                      NavigationDestination(
                        icon: const Icon(Icons.home_outlined),
                        label: l10n.t('navHome'),
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.local_florist_outlined),
                        label: l10n.t('navDevices'),
                      ),
                      NavigationDestination(
                        icon: const KawaiiCactus(size: 24),
                        label: l10n.t('navAssistant'),
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.bar_chart_outlined),
                        label: l10n.t('navAnalysis'),
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.description_outlined),
                        label: l10n.t('navHistory'),
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.person_outline),
                        label: l10n.t('navProfile'),
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.settings_outlined),
                        label: l10n.t('navSettings'),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

enum _AuthScreen { login, register, forgotPassword }

enum _AppScreen {
  home,
  devices,
  assistant,
  analysis,
  alerts,
  history,
  plans,
  profile,
  settings,
}
