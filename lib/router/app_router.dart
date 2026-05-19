import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/super_admin/super_admin_shell.dart';
import '../screens/super_admin/dashboard_screen.dart';
import '../screens/super_admin/companies_screen.dart';
import '../screens/super_admin/users_screen.dart';
import '../screens/company/company_shell.dart';
import '../screens/company/ticket_list_screen.dart';
import '../screens/company/create_ticket_screen.dart';
import '../screens/company/edit_ticket_screen.dart';
import '../screens/company/reconciliation_screen.dart';
import '../screens/company/agencies_screen.dart';
import '../screens/company/settings_screen.dart';
import '../screens/company/tour_list_screen.dart';
import '../screens/company/create_tour_screen.dart';
import '../screens/company/tour_detail_screen.dart';
import '../screens/company/manual_ticket_screen.dart';
import '../screens/company/employee_screen.dart';

import '../screens/dt_company/dt_company_shell.dart';
import '../screens/dt_company/ticket_list_screen.dart' as dt;
import '../screens/dt_company/create_ticket_screen.dart' as dt;
import '../screens/dt_company/edit_ticket_screen.dart' as dt;
import '../screens/dt_company/reconciliation_screen.dart' as dt;
import '../screens/dt_company/agencies_screen.dart' as dt;
import '../screens/dt_company/settings_screen.dart' as dt;
import '../screens/dt_company/tour_list_screen.dart' as dt;
import '../screens/dt_company/create_tour_screen.dart' as dt;
import '../screens/dt_company/tour_detail_screen.dart' as dt;
import '../screens/dt_company/manual_ticket_screen.dart' as dt;
import '../screens/dt_company/employee_screen.dart' as dt;

class AppRouter {
  static GoRouter router(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: '/login',
      refreshListenable: authProvider,
      redirect: (context, state) {
        // Init bitmediyse splash veya loading gösterilebilir ama şimdilik bekletiyoruz.
        if (!authProvider.isInitDone) return null;

        final isLoggedIn = authProvider.isAuthenticated;
        final isLoginRoute = state.matchedLocation == '/login';

        if (!isLoggedIn && !isLoginRoute) return '/login';
        if (isLoggedIn && isLoginRoute) {
          if (authProvider.isSuperAdmin) return '/admin/dashboard';
          if (authProvider.isDtCompany) return '/dt/tickets';
          return '/company/tickets';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),

        // ── SUPER ADMIN SHELL ──
        ShellRoute(
          builder: (context, state, child) => SuperAdminShell(child: child),
          routes: [
            GoRoute(
              path: '/admin/dashboard',
              builder: (context, state) => const DashboardScreen(),
            ),
            GoRoute(
              path: '/admin/companies',
              builder: (context, state) => const CompaniesScreen(),
            ),
            GoRoute(
              path: '/admin/users',
              builder: (context, state) => const UsersScreen(),
            ),
          ],
        ),

        // ── COMPANY SHELL ──
        ShellRoute(
          builder: (context, state, child) => CompanyShell(child: child),
          routes: [
            GoRoute(
              path: '/company/tickets',
              builder: (context, state) => const TicketListScreen(),
            ),
            GoRoute(
              path: '/company/tickets/create',
              builder: (context, state) => const CreateTicketScreen(),
            ),
            GoRoute(
              path: '/company/tickets/edit/:id',
              builder: (context, state) {
                final ticketId = state.pathParameters['id']!;
                return EditTicketScreen(ticketId: ticketId);
              },
            ),
            GoRoute(
              path: '/company/reconciliation',
              builder: (context, state) => const ReconciliationScreen(),
            ),
            GoRoute(
              path: '/company/tours',
              builder: (context, state) => const TourListScreen(),
            ),
            GoRoute(
              path: '/company/tours/create',
              builder: (context, state) => const CreateTourScreen(),
            ),
            GoRoute(
              path: '/company/tours/:id',
              builder: (context, state) {
                final tourId = state.pathParameters['id']!;
                return TourDetailScreen(tourId: tourId);
              },
            ),
            GoRoute(
              path: '/company/tickets/manual',
              builder: (context, state) => const ManualTicketScreen(),
            ),
            GoRoute(
              path: '/company/employees',
              builder: (context, state) => const EmployeeScreen(),
            ),
            GoRoute(
              path: '/company/agencies',
              builder: (context, state) => const AgenciesScreen(),
            ),
            GoRoute(
              path: '/company/settings',
              builder: (context, state) => const SettingsScreen(),
            ),
          ],
        ),

        // ── DT COMPANY SHELL ──
        ShellRoute(
          builder: (context, state, child) => DtCompanyShell(child: child),
          routes: [
            GoRoute(
              path: '/dt/tickets',
              builder: (context, state) => const dt.TicketListScreen(),
            ),
            GoRoute(
              path: '/dt/tickets/create',
              builder: (context, state) => const dt.CreateTicketScreen(),
            ),
            GoRoute(
              path: '/dt/tickets/edit/:id',
              builder: (context, state) {
                final ticketId = state.pathParameters['id']!;
                return dt.EditTicketScreen(ticketId: ticketId);
              },
            ),
            GoRoute(
              path: '/dt/reconciliation',
              builder: (context, state) => const dt.ReconciliationScreen(),
            ),
            GoRoute(
              path: '/dt/tours',
              builder: (context, state) => const dt.TourListScreen(),
            ),
            GoRoute(
              path: '/dt/tours/create',
              builder: (context, state) => const dt.CreateTourScreen(),
            ),
            GoRoute(
              path: '/dt/tours/:id',
              builder: (context, state) {
                final tourId = state.pathParameters['id']!;
                return dt.TourDetailScreen(tourId: tourId);
              },
            ),
            GoRoute(
              path: '/dt/tickets/manual',
              builder: (context, state) => const dt.ManualTicketScreen(),
            ),
            GoRoute(
              path: '/dt/agencies',
              builder: (context, state) => const dt.AgenciesScreen(),
            ),
            GoRoute(
              path: '/dt/employees',
              builder: (context, state) => const dt.EmployeeScreen(),
            ),
            GoRoute(
              path: '/dt/settings',
              builder: (context, state) => const dt.SettingsScreen(),
            ),
          ],
        ),
      ],
    );
  }
}
