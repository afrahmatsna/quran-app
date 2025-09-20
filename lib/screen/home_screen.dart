import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:quran_app/core/config.dart';
import 'package:quran_app/models/surahs.dart';
import 'package:quran_app/screen/surah_details_screen.dart';
import 'package:quran_app/widgets/quran_title.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const String routeName = '/';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Surahs>> data;

  Future<List<Surahs>> _fetchChapters() async {
    try {
      final response = await http.get(
        Uri.parse('${Config.baseApiUrl}/surah.json'),
      );
      if (response.statusCode == 200) {
        final List<dynamic> json = jsonDecode(response.body);
        final List<Surahs> chapters = json
            .map((e) => Surahs.fromJson(e))
            .toList();
        return chapters;
      } else {
        throw Exception('Failed to load chapters');
      }
    } catch (e) {
      log(e.toString());
      throw Exception('Failed to load chapters');
    }
  }

  @override
  void initState() {
    super.initState();
    data = _fetchChapters();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            try {
              final newData = await _fetchChapters();
              setState(() {
                // Perbaikan: gunakan Future.value untuk menghindari error tipe
                data = Future.value(newData);
              });
            } catch (e) {
              print('Error saat refresh data: $e');
            }
          },
          child: Column(
            children: [
              // Header Section
              Container(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.home_outlined,
                          size: 24,
                          color: Colors.black87,
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Quran App',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    const Icon(
                      Icons.search_outlined,
                      size: 24,
                      color: Colors.grey,
                    ),
                  ],
                ),
              ),

              // Tab Section
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _buildTab('Surah', true),
                    const SizedBox(width: 24),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Surah List
              Expanded(
                child: FutureBuilder<List<Surahs>>(
                  future: data,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Colors.blueGrey,
                        ),
                      );
                    } else if (snapshot.hasError) {
                      return Center(child: Text(snapshot.error.toString()));
                    } else if (snapshot.hasData) {
                      return ListView.separated(
                        separatorBuilder: (context, index) {
                          return const Divider(height: 1);
                        },
                        shrinkWrap: false,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: snapshot.data!.length,
                        itemBuilder: (context, index) {
                          final Surahs surah = snapshot.data![index];
                          return QuranTile(
                            onTap: () {
                              Navigator.of(context).pushNamed(
                                SurahDetailsScreen.routeName,
                                arguments: index + 1,
                              );
                            },
                            versesnumber: index + 1,
                            surahName: surah.surahName!,
                            revelationPlace: surah.revelationPlace!,
                            totalAyah: surah.totalAyah!,
                            surahNameArabic: surah.surahNameArabic!,
                          );
                        },
                      );
                    } else {
                      return const Center(child: Text('No data available'));
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(String title, bool isSelected) {
    return Column(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? Colors.blueGrey : Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        if (isSelected)
          Container(
            height: 2,
            width: 40,
            decoration: BoxDecoration(
              color: Colors.blueGrey,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
      ],
    );
  }
}
