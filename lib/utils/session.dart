import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/bill_provider.dart';
import '../providers/house_provider.dart';
import '../providers/tenant_provider.dart';

void signOut(BuildContext context) {
  context.read<HouseProvider>().clear();
  context.read<TenantProvider>().clear();
  context.read<BillProvider>().clear();
  context.read<AuthProvider>().logout();
}