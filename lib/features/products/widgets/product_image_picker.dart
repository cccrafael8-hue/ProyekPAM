import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/media_service.dart';

class ProductImagePicker extends StatefulWidget {
  final XFile? initialImage;
  final ValueChanged<XFile?> onImageSelected;

  const ProductImagePicker({
    super.key,
    this.initialImage,
    required this.onImageSelected,
  });

  @override
  State<ProductImagePicker> createState() =>
      _ProductImagePickerState();
}

class _ProductImagePickerState
    extends State<ProductImagePicker> {
  final MediaService _mediaService = MediaService();

  XFile? _image;

  @override
  void initState() {
    super.initState();
    _image = widget.initialImage;
  }

  Future<void> _pickImage(ImageSource source) async {
    final image = source == ImageSource.gallery
        ? await _mediaService.pickFromGallery()
        : await _mediaService.takePhoto();

    if (image != null) {
      setState(() {
        _image = image;
      });

      widget.onImageSelected(image);
    }
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Ambil Foto'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Foto Produk',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),

        GestureDetector(
          onTap: _showPickerOptions,
          child: Container(
            width: double.infinity,
            height: 180,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: _image == null
                ? const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 45,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 8),
                      Text('Pilih gambar produk'),
                      Text(
                        'Galeri atau kamera',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: FutureBuilder(
                      future: _image!.readAsBytes(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        return Image.memory(
                          snapshot.data!,
                          width: double.infinity,
                          height: 180,
                          fit: BoxFit.cover,
                        );
                      },
                    ),
                  ),
          ),
        ),

        const SizedBox(height: 8),

        TextButton.icon(
          onPressed: _showPickerOptions,
          icon: const Icon(Icons.edit),
          label: const Text('Pilih atau Ganti Gambar'),
        ),
      ],
    );
  }
}
