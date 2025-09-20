import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:quran_app/core/config.dart';
import 'package:quran_app/models/surah_details.dart';
// import 'package:quran_app/widgets/surah_card.dart';

class SurahDetailsScreen extends StatefulWidget {
  final int surahNumber;
  const SurahDetailsScreen({super.key, required this.surahNumber});

  static const String routeName = '/surah_details';

  @override
  State<SurahDetailsScreen> createState() => _SurahDetailsScreenState();
}

class _SurahDetailsScreenState extends State<SurahDetailsScreen> {
  late Future<SurahDetails> data;
  final AudioPlayer player = AudioPlayer();

  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  // Stream Subscriptions
  late StreamSubscription<PlayerState> _playerStateSubscription;
  late StreamSubscription<Duration?> _durationSubscription;
  late StreamSubscription<Duration> _positionSubscription;

  @override
  void initState() {
    super.initState();
    data = _fetchSurah();

    // Listen player state changes
    _playerStateSubscription = player.playerStateStream.listen((state) {
      final playing = state.playing;
      final processingState = state.processingState;
      if (processingState == ProcessingState.completed) {
        // Audio selesai, reset state
        player.seek(Duration.zero);
        player.pause();
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
        });
      } else {
        setState(() {
          _isPlaying = playing;
        });
      }
      //audio selesai -> reset state + state play jd pouse
      if (processingState == ProcessingState.completed) {
        player.seek(Duration.zero);
        player.pause();
      }
    });

    // Listen duration changes
    _durationSubscription = player.durationStream.listen((duration) {
      if (duration != null) {
        setState(() {
          _duration = duration;
        });
      }
    });

    // Listen position changes
    _positionSubscription = player.positionStream.listen((position) {
      setState(() {
        _position = position;
      });
    });
  }

  Future<SurahDetails> _fetchSurah() async {
    try {
      final response = await http.get(
        Uri.parse('${Config.baseApiUrl}/${widget.surahNumber}.json'),
      );
      if (response.statusCode == 200) {
        return surahDetailsFromJson(response.body);
      } else {
        throw Exception('Failed to load surah details');
      }
    } catch (e) {
      log(e.toString());
      throw Exception('Failed to load surah details');
    }
  }

  @override
  void dispose() {
    _playerStateSubscription.cancel();
    _durationSubscription.cancel();
    _positionSubscription.cancel();
    player.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F9FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_outlined, color: Colors.black87),
            onPressed: () {},
          ),
        ],
      ),
      body: FutureBuilder<SurahDetails>(
        future: data,
        builder: (context, asyncSnapshot) {
          if (asyncSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.blueGrey),
            );
          } else if (asyncSnapshot.hasError) {
            return Center(child: Text(asyncSnapshot.error.toString()));
          } else if (asyncSnapshot.hasData) {
            final surahData = asyncSnapshot.data!;
            final firstReciterAudio =
                (surahData.audio != null && surahData.audio!.isNotEmpty)
                ? surahData.audio!.values.first
                : null;

            return Stack(
              children: [
                // Main scroll view with padding for audio player space
                Padding(
                  padding: const EdgeInsets.only(bottom: 120),
                  child: RefreshIndicator(
                    onRefresh: () async {
                      setState(() {
                        data = _fetchSurah();
                      });
                    },
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        // Surah Card with modern design instead of pink background
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF00796B), Color(0xFF00796B)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              // Decorative icon
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(50),
                                ),
                                child: const Icon(
                                  Icons.star_outline,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                surahData.surahName ?? '',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                surahData.surahNameTranslation ?? '',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${surahData.revelationPlace} • ${surahData.totalAyah} Verses',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (surahData.surahNo != 1 &&
                            surahData.surahNo != 9) ...[
                          const SizedBox(height: 16),
                          Image.asset(
                            'assets/images/Bismillah.png',
                            height: 100,
                          ),
                          const SizedBox(height: 16),
                        ],
                        const SizedBox(height: 16),

                        // List of Ayah with original structure but new styling
                        ListView.separated(
                          physics: const NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 16),
                          itemCount: surahData.arabic1?.length ?? 0,
                          itemBuilder: (context, index) {
                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Top row with verse number and actions
                                  Row(
                                    children: [
                                      // Verse number with blueGrey circle instead of pink
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: Colors.blueGrey,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${index + 1}',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),

                                      const Spacer(),

                                      // Action buttons
                                      Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(
                                              Icons.play_arrow_outlined,
                                              color: Colors.blueGrey,
                                              size: 20,
                                            ),
                                            onPressed: () {},
                                            constraints: const BoxConstraints(),
                                            padding: const EdgeInsets.all(4),
                                          ),
                                          const SizedBox(width: 8),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.share_outlined,
                                              color: Colors.blueGrey,
                                              size: 20,
                                            ),
                                            onPressed: () {},
                                            constraints: const BoxConstraints(),
                                            padding: const EdgeInsets.all(4),
                                          ),
                                          const SizedBox(width: 8),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.bookmark_border_outlined,
                                              color: Colors.blueGrey,
                                              size: 20,
                                            ),
                                            onPressed: () {},
                                            constraints: const BoxConstraints(),
                                            padding: const EdgeInsets.all(4),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 6),

                                  // Arabic verse text with same structure as original
                                  Text(
                                    surahData.arabic1![index],
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 6),

                                  // English translation with same structure as original
                                  if (surahData.english != null &&
                                      surahData.english!.length > index)
                                    Text(
                                      surahData.english![index],
                                      style: const TextStyle(
                                        fontStyle: FontStyle.italic,
                                        fontSize: 14,
                                        color: Colors.black87,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),

                // Sticky audio player container at bottom - exact same logic as original
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          blurRadius: 10,
                          color: Colors.black12,
                          offset: Offset(0, -2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 8,
                            ),
                            activeTrackColor: Colors.blueGrey,
                            inactiveTrackColor: Colors.blueGrey.withOpacity(
                              0.3,
                            ),
                            thumbColor: Colors.blueGrey,
                          ),
                          child: Slider(
                            min: 0,
                            max: _duration.inMilliseconds.toDouble(),
                            value: _position.inMilliseconds
                                .clamp(0, _duration.inMilliseconds)
                                .toDouble(),
                            onChanged: (value) async {
                              await player.seek(
                                Duration(milliseconds: value.toInt()),
                              );
                            },
                          ),
                        ),

                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                firstReciterAudio?.reciter ?? 'No Reciter',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                            ),

                            FilledButton.icon(
                              onPressed: () async {
                                if (firstReciterAudio?.url != null) {
                                  try {
                                    if (_isPlaying) {
                                      await player.pause();
                                    } else {
                                      if (player.processingState ==
                                          ProcessingState.idle) {
                                        await player.setUrl(
                                          firstReciterAudio!.url!,
                                        );
                                      }
                                      await player.play();
                                    }
                                  } catch (e) {
                                    log('Audio play error: $e');
                                  }
                                }
                              },
                              icon: Icon(
                                _isPlaying ? Icons.pause : Icons.play_arrow,
                              ),
                              label: Text(_isPlaying ? 'Pause' : 'Play'),
                            ),

                            const SizedBox(width: 12),

                            Text(
                              _formatDuration(_position),
                              style: const TextStyle(fontSize: 14),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          } else {
            return const Center(child: Text('No data'));
          }
        },
      ),
    );
  }
}
