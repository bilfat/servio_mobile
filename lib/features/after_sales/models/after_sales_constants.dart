/// Static UI choice constants for warranty claim reasons and order review tags.
class AfterSalesConstants {
  const AfterSalesConstants._();

  static const List<String> productClaimReasons = [
    'Produk tidak berfungsi / mati total',
    'Komponen tidak cocok / cacat bawaan',
    'Kebocoran atau kerusakan fisik saat diterima',
    'Kinerja menurun dalam masa garansi',
  ];

  static const List<String> serviceClaimReasons = [
    'Kendala yang sama kambuh kembali',
    'Kebocoran air / freon setelah pengerjaan',
    'Bunyi bising atau getaran tidak wajar',
    'Hasil perbaikan belum tuntas sesuai SOP',
  ];

  static const List<String> reviewPresetTags = [
    'Sangat Tepat Waktu',
    'Pengerjaan Bersih & Rapi',
    'Kualitas Produk Original & Sesuai',
    'Kemasan Aman & Rapi',
    'Penjelasan Sangat Jelas',
    'Pelayanan Ramah & Responsif',
    'Harga Transparan Sesuai',
  ];
}
