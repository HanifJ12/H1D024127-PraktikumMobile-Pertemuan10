import 'package:material_ui/material_ui.dart';
import 'package:tokokita/bloc/produk_bloc.dart';
import 'package:tokokita/model/produk.dart';
import 'package:tokokita/ui/produk_form.dart';
import 'package:tokokita/ui/produk_page.dart';
import 'package:tokokita/widget/warning_dialog.dart';

class ProdukDetail extends StatefulWidget {
  final Produk? produk;

  const ProdukDetail({super.key, this.produk});

  @override
  State<ProdukDetail> createState() => _ProdukDetailState();
}

class _ProdukDetailState extends State<ProdukDetail> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: Center(
        child: Column(
          children: [
            Text(
              'Kode : ${widget.produk!.kodeProduk}',
              style: const TextStyle(fontSize: 20.0),
            ),
            Text(
              'Nama : ${widget.produk!.namaProduk}',
              style: const TextStyle(fontSize: 18.0),
            ),
            Text(
              'Harga : Rp. ${widget.produk!.hargaProduk.toString()}',
              style: const TextStyle(fontSize: 18.0),
            ),
            _tombolHapusEdit(),
          ],
        ),
      ),
    );
  }

  Widget _tombolHapusEdit() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Tombol Edit
        OutlinedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ProdukForm(produk: widget.produk!),
              ),
            );
          },
          child: const Text('EDIT'),
        ),
        // Tombol Hapus
        OutlinedButton(
          onPressed: () => confirmHapus(),
          child: const Text('DELETE'),
        ),
      ],
    );
  }

  void confirmHapus() {
    final AlertDialog alertDialog = AlertDialog(
      content: const Text('Yakin ingin menghapus data ini?'),
      actions: [
        // Tombol hapus
        OutlinedButton(
          onPressed: () async {
            Navigator.pop(context);
            try {
              await ProdukBloc.deleteProduk(id: widget.produk!.id);
              if (!mounted) return;
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const ProdukPage()),
              );
            } catch (error) {
              if (!mounted) return;
              showDialog(
                context: context,
                builder: (BuildContext dialogContext) => const WarningDialog(
                  description: 'Hapus gagal, silahkan coba lagi',
                ),
              );
            }
          },
          child: const Text('Ya'),
        ),
        // Tombol batal
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    );

    showDialog(builder: (context) => alertDialog, context: context);
  }
}
