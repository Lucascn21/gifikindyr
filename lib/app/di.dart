import '../../data/repositories/gif_job_repository.dart';
import '../../data/repositories/tool_repository.dart';
import '../../data/services/ffmpeg_service.dart';
import '../../data/services/gif_patcher_service.dart';
import '../../data/services/media_probe_service.dart';
import '../../data/services/process_runner_service.dart';
import '../../data/services/settings_storage_service.dart';
import '../../data/services/tool_locator_service.dart';
import '../../data/services/ytdlp_service.dart';
import '../ui/home/home_viewmodel.dart';
import '../ui/settings/settings_viewmodel.dart';

/// Simple constructor-based dependency container (no magic globals).
final class AppDependencies {
  AppDependencies._({
    required this.storageService,
    required this.toolRepository,
    required this.gifJobRepository,
    required this.homeViewModel,
    required this.settingsViewModel,
  });

  factory AppDependencies.create() {
    const processRunner = SystemProcessRunner();
    const ytDlpService = YtDlpService();
    const ffmpegService = FfmpegService();
    const gifPatcherService = GifPatcherService();
    final storageService = SettingsStorageService();
    final toolLocator = ToolLocatorService(processRunner: processRunner);

    final toolRepository = ToolRepository(
      locator: toolLocator,
      processRunner: processRunner,
      ytDlpService: ytDlpService,
    );
    final probeService = MediaProbeService(
      processRunner: processRunner,
      toolRepository: toolRepository,
    );
    final gifJobRepository = GifJobRepository(
      toolRepository: toolRepository,
      processRunner: processRunner,
      ytDlpService: ytDlpService,
      ffmpegService: ffmpegService,
      gifPatcherService: gifPatcherService,
    );

    return AppDependencies._(
      storageService: storageService,
      toolRepository: toolRepository,
      gifJobRepository: gifJobRepository,
      homeViewModel: HomeViewModel(
        gifJobRepository: gifJobRepository,
        storageService: storageService,
        probeService: probeService,
      ),
      settingsViewModel: SettingsViewModel(
        toolRepository: toolRepository,
        storageService: storageService,
      ),
    );
  }

  final SettingsStorageService storageService;
  final ToolRepository toolRepository;
  final GifJobRepository gifJobRepository;
  final HomeViewModel homeViewModel;
  final SettingsViewModel settingsViewModel;

  void dispose() {
    homeViewModel.dispose();
    settingsViewModel.dispose();
  }
}
