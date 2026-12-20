- Nơi chứa các tính năng của hệ thống
- Một feature chứa:
  1. screen.dart: Giao diện của app
  2. model.dart: Cấu hình các mo đun của màn hình
  3. query.dart: Nơi khai báo các câu lệnh truy vấn database(Truy vấn DB_local, Truy vấn DB_server)
     VD: String LOGIN = """SELECT * FROM acccount WHERE user == { $user} AND password={ $password} """
  4. controller.dart: Xử lý logic của màn hình.
