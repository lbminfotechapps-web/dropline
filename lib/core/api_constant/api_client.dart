class ApiClient {
  ////////////server/////////////////////////
  static const String baseUrl = "https://lbmsites.in/dropline/MobileApi/App";
  static const String documentBaseUrl =
      "https://lbmsites.in/dropline/uploads/certificate_files/";

  static const String imageRecord =
      "https://lbmsites.in/dropline/uploads/time_slot_files/";

  /////////////////Local////////////////////////////

  //   static const String baseUrl =
  //       "http://192.168.1.253:85/dropline/MobileApi/App";

  //   static const String documentBaseUrl =
  //       "http://192.168.1.253:85/dropline/uploads/certificate_files/";

  //   static const String imageRecord =
  //       "http://192.168.1.253:85/dropline/uploads/time_slot_files/";

  static const String submitMultipleCompanyAdminOwner =
      '/submit_multiple_company_admin_owner';
  static const String getAdminPendingInvitation =
      '/get_admin_pending_invitation';
  static const String update_admin_invitation = '/update_admin_invitation';
  static const String submit_company_admin_owner =
      '/submit_company_admin_owner';
  static const String getSubCompany = '/get_sub_company';
  //static const String baseUrl = "https://lbmsites.in/dropline/MobileApi/App";

  static const String submitShareProfile = '/submit_share_profile';
  static const String verifyMobileNo = '/verify_mobile_no';
  static const String userLoginVerify = '/user_login_verify';
  static const String login = '/login';
  static const String getCountry = '/get_country';
  static const String getJobTrade = '/get_job_trade';
  static const String getUserProfile = '/get_user_profile';
  static const String updateUserProfile = '/update_user_profile';

  static const String getProject = "/get_project";

  static const String getTimeSlot = '/get_time_slot';

  static const String punchIn = "/submit_inpunch";

  static const String submitProject = "/submit_project";
  static const String get_trade = "/get_trade";
  // static const String submit_sub_company = "/submit_sub_company";
  static const String get_role_task_define = "/get_role_task_define";
  static const String get_role = '/get_role';
  static const String submit_event_category = '/submit_event_category';
  static const String get_event_category = '/get_event_category';
  static const String submit_event_data = '/submit_event_data';

  static const String submitSubCompanies = '/submit_sub_company';
  static const String getCompanies = '/get_company';
  static const String getContractorsType = '/get_contractors_type';
  static const String getContractors = '/get_contractors';
  static const String getProjectArea = '/get_project_area';
  static const String getProjectTimeSlotFiles = '/get_project_time_slot_files';
  static const String saveTimeSlotData = '/save_time_slot_data';
  static const String getEventCategoryWise = '/get_event_category_wise';
  static const String getEventCategory = '/get_event_category';

  static const String submitProjectArea = '/submit_project_area';
  static const String submitCertificate = '/submit_certificate';
  static const String getCertificate = '/get_certificate';
  static const String submitProjectShift = '/submit_project_shift_det';

  static const String getProjectShift = '/get_project_shift_det';
  static const String verifyOtp = '/verify_otp';
  static const String submitInvitePerson = '/submit_invite_person';
  static const String getAdminInvite = '/get_invite_people';
  static const String getSendReceivedCards = '/get_share_profile_det';
  static const String shareRecordData = '/submit_file_shared_data';

  static const String getSentReceivedRecord = '/get_shared_files_data';
  static const String getUserProjectAccess = '/get_user_project_access_control';

  static const String submitCertificateInvite =
      '/submit_certificate_invite_person';

  static const String updateMainArea = '/update_building_name';
  static const String updateSubArea = '/update_level_name';

  static const String updateSmallerArea = '/update_apprtment_name';

  static const String updateSmallestArea = '/update_room_name';

  static const String deleteMainArea = '/delete_building_name';
  static const String deleteSubArea = '/delete_level_name';

  static const String deleteSmallerArea = '/delete_apprtment_name';

  static const String deleteSmallestArea = '/delete_room_name';

  static const String updateProjectevent = '/update_project_event_name';
  static const String deleteProjectevent = '/delete_project_event_name';
  static const String certificateSendReceived = '/get_certificate_share_det';
  static const String updateRecordFile = '/update_files_notes_det';
    static const String notifications = '/get_user_notification';

      static const String flushNotification = '/update_notification_flag';
    
  
}
