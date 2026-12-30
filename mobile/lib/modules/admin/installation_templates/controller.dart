import 'package:metalift_mobile/modules/admin/shared/controller_support.dart';
import 'package:metalift_mobile/modules/admin/shared/model.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_templates_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_installation_template_activate_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_installation_template_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_installation_templates_seed_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_project_installation_template_api.dart';

/// Điều phối quản trị mẫu checklist lắp đặt cho Admin.
class AdminInstallationTemplatesController extends AdminControllerSupport {
  /// Tạo controller từ các endpoint quản trị mẫu lắp đặt.
  AdminInstallationTemplatesController({
    required this.listApi,
    required this.createApi,
    required this.seedDefaultsApi,
    required this.activateApi,
    required this.assignProjectTemplateApi,
  });

  final GetAdminTemplatesApi listApi;
  final PostAdminInstallationTemplateApi createApi;
  final PostAdminInstallationTemplatesSeedApi seedDefaultsApi;
  final PostAdminInstallationTemplateActivateApi activateApi;
  final PostAdminProjectInstallationTemplateApi assignProjectTemplateApi;

  /// Đọc tất cả mẫu checklist lắp đặt (ACTIVE, DRAFT, RETIRED).
  Future<List<AdminJson>> loadTemplates() =>
      readList(listApi.call(queryParameters: const {'includeAll': true}));

  /// Khởi tạo nhanh bộ mẫu chuẩn QT-KT-01 cho thang kính và hố gạch.
  Future<List<AdminJson>> seedDefaultTemplates() =>
      readList(seedDefaultsApi.call());

  /// Tạo mẫu checklist lắp đặt mới.
  Future<AdminJson> createTemplate(Map<String, Object?> payload) =>
      readData(createApi.call(data: payload));

  /// Kích hoạt một mẫu checklist lắp đặt.
  Future<AdminJson> activateTemplate(String templateId) => readData(
    activateApi.call(pathParameters: {'templateId': templateId}),
  );

  /// Gán mẫu checklist đang hiệu lực cho một dự án.
  Future<AdminJson> assignProjectTemplate({
    required String projectId,
    required String templateId,
  }) => readData(
    assignProjectTemplateApi.call(
      pathParameters: {'projectId': projectId},
      data: {'templateId': templateId},
    ),
  );
}
