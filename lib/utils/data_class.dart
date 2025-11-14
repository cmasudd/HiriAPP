class DataClass {
  // Variable compartida
  String latitude = '';
  String longitude = '';

  // Constructor privado
  DataClass._privateConstructor();

  // Instancia única del Singleton
  static final DataClass instance = DataClass._privateConstructor();
}
