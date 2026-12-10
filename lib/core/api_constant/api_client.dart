class ApiClient {
  static const String submitMultipleCompanyAdminOwner =
      '/submit_multiple_company_admin_owner';
  static const String getAdminPendingInvitation =
      '/get_admin_pending_invitation';
  static const String update_admin_invitation = '/update_admin_invitation';
  static const String submit_company_admin_owner =
      '/submit_company_admin_owner';
  static const String getSubCompany = '/get_sub_company';
  //static const String baseUrl = "https://lbmsites.in/dropline/MobileApi/App";
  static const String baseUrl =
      "http://192.168.1.253:85/dropline/MobileApi/App";

  static const String documentBaseUrl =
      "http://192.168.1.253:85/dropline/uploads/certificate_files/";

  static const String login = '/login';

  static const String getProject = "/get_project";
  static const String get_Project = "/get_project";

  static const String getTimeSlot = '/get_time_slot';

  static const String punchIn = "/submit_inpunch";

  static const String submitProject = "/submit_project";
  static const String get_trade = "/get_trade";
  // static const String submit_sub_company = "/submit_sub_company";
  static const String get_role_task_define = "/get_role_task_define";
  static const String get_role = '/get_role';

  static const String submitSubCompanies = '/submit_sub_company';
  static const String getCompanies = '/get_company';
  static const String getProjectArea = '/get_project_area';
  static const String saveTimeSlotData = '/save_time_slot_data';

  static const String submitProjectArea = '/submit_project_area';
  static const String submitCertificate = '/submit_certificate';
  static const String getCertificate = '/get_certificate';
  static const String submitProjectShift = '/submit_project_shift_det';
}
