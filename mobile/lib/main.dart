import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:metalift_mobile/app.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/database.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/modules/admin/init.dart';
import 'package:metalift_mobile/modules/auth/init.dart';
import 'package:metalift_mobile/modules/common/init.dart';
import 'package:metalift_mobile/modules/customer/init.dart';
import 'package:metalift_mobile/modules/engineer/init.dart';
import 'package:metalift_mobile/modules/sale/init.dart';
import 'package:metalift_mobile/modules/shared/init.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: 'app.env');

  final setting = Setting();
  final database = await AppDatabase.open(setting: setting);
  final authServiceApi = ServiceApi(setting: setting);
  final auth = AuthModule(
    authServiceApi: authServiceApi,
    database: database,
    setting: setting,
  );
  final serviceApi = ServiceApi(setting: setting, authSession: auth.login);
  final shared = SharedModule(serviceApi: serviceApi, setting: setting);
  final admin = AdminModule(
    serviceApi: serviceApi,
    setting: setting,
    roleApi: shared.roleApi,
  );
  final common = CommonModule(api: shared.roleApi);
  final customer = CustomerModule(api: shared.roleApi);
  final engineer = EngineerModule(api: shared.roleApi);
  final sale = SaleModule(api: shared.roleApi);

  runApp(
    MetaLiftApp(
      setting: setting,
      database: database,
      authServiceApi: authServiceApi,
      serviceApi: serviceApi,
      admin: admin,
      auth: auth,
      common: common,
      customer: customer,
      engineer: engineer,
      sale: sale,
      shared: shared,
    ),
  );
}
