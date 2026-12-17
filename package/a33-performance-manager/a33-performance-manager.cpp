#include <SDL2/SDL.h>
#include "imgui.h"
#include "imgui_impl_sdl2.h"
#include "imgui_impl_sdlrenderer2.h"

#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <dirent.h>
#include <fstream>
#include <ctime>
#include <iomanip>
#include <sstream>
#include <string>
#include <sys/utsname.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <unistd.h>
#include <vector>

namespace {

std::string trim(const std::string& s) {
    const std::string::size_type first = s.find_first_not_of(" \t\r\n");
    if (first == std::string::npos) return "";
    return s.substr(first, s.find_last_not_of(" \t\r\n") - first + 1);
}

std::string readText(const std::string& path) {
    std::ifstream file(path.c_str());
    if (!file) return "";
    std::ostringstream out;
    out << file.rdbuf();
    return trim(out.str());
}

bool readInteger(const std::string& path, long long& value) {
    const std::string text = readText(path);
    if (text.empty()) return false;
    char* end = NULL;
    const long long parsed = std::strtoll(text.c_str(), &end, 10);
    if (end == text.c_str()) return false;
    value = parsed;
    return true;
}

std::string cpuField(const std::string& key) {
    std::ifstream file("/proc/cpuinfo");
    std::string line;
    while (std::getline(file, line)) {
        const std::string::size_type split = line.find(':');
        if (split != std::string::npos && trim(line.substr(0, split)) == key)
            return trim(line.substr(split + 1));
    }
    return "";
}

int cpuCount() {
    std::ifstream file("/proc/cpuinfo");
    std::string line;
    int count = 0;
    while (std::getline(file, line)) {
        if (line.find("processor") == 0 && line.find(':') != std::string::npos)
            ++count;
    }
    return count;
}

std::string firstPolicyPath() {
    const char* root = "/sys/devices/system/cpu/cpufreq";
    DIR* dir = opendir(root);
    if (dir) {
        std::vector<std::string> entries;
        struct dirent* entry = NULL;
        while ((entry = readdir(dir)) != NULL) {
            if (std::strncmp(entry->d_name, "policy", 6) == 0)
                entries.push_back(entry->d_name);
        }
        closedir(dir);
        std::sort(entries.begin(), entries.end());
        if (!entries.empty()) return std::string(root) + "/" + entries[0];
    }
    const std::string fallback = "/sys/devices/system/cpu/cpu0/cpufreq";
    return access(fallback.c_str(), R_OK) == 0 ? fallback : "";
}

std::string policyValue(const std::string& name) {
    const std::string base = firstPolicyPath();
    return base.empty() ? "" : readText(base + "/" + name);
}

std::string formatMHz(const std::string& path) {
    long long khz = 0;
    if (!readInteger(path, khz) || khz <= 0) return "Nao informado";
    char buffer[48];
    std::snprintf(buffer, sizeof(buffer), "%.0f MHz", khz / 1000.0);
    return buffer;
}

std::string frequencyList() {
    std::string raw = policyValue("scaling_available_frequencies");
    if (raw.empty()) return "Kernel nao expoe scaling_available_frequencies";
    std::istringstream input(raw);
    std::ostringstream output;
    long long khz = 0;
    bool first = true;
    while (input >> khz) {
        if (!first) output << "  |  ";
        output << (khz / 1000) << " MHz";
        first = false;
    }
    return first ? raw : output.str();
}

struct TickSample {
    unsigned long long total;
    unsigned long long idle;
    TickSample() : total(0), idle(0) {}
};

TickSample readCpuTicks() {
    TickSample sample;
    std::ifstream file("/proc/stat");
    std::string label;
    unsigned long long user = 0, nice = 0, system = 0, idle = 0;
    unsigned long long iowait = 0, irq = 0, softirq = 0, steal = 0;
    if (file >> label >> user >> nice >> system >> idle >> iowait
             >> irq >> softirq >> steal && label == "cpu") {
        sample.idle = idle + iowait;
        sample.total = user + nice + system + idle + iowait + irq + softirq + steal;
    }
    return sample;
}

class CpuUsage {
public:
    CpuUsage() : previous(readCpuTicks()), percent(0.0f) {}
    void update() {
        const TickSample current = readCpuTicks();
        if (current.total > previous.total) {
            const unsigned long long total = current.total - previous.total;
            const unsigned long long idle = current.idle >= previous.idle
                ? current.idle - previous.idle : 0;
            if (total > 0) {
                const float busy = 100.0f * (float)(total - std::min(total, idle)) / (float)total;
                percent = std::max(0.0f, std::min(100.0f, busy));
            }
        }
        previous = current;
    }
    float value() const { return percent; }
private:
    TickSample previous;
    float percent;
};

struct ThermalZone {
    std::string name;
    double celsius;
};

std::vector<ThermalZone> readThermalZones() {
    std::vector<ThermalZone> zones;
    DIR* dir = opendir("/sys/class/thermal");
    if (!dir) return zones;
    struct dirent* entry = NULL;
    while ((entry = readdir(dir)) != NULL) {
        if (std::strncmp(entry->d_name, "thermal_zone", 12) != 0) continue;
        const std::string base = std::string("/sys/class/thermal/") + entry->d_name;
        long long raw = 0;
        if (!readInteger(base + "/temp", raw)) continue;
        ThermalZone zone;
        zone.name = readText(base + "/type");
        if (zone.name.empty()) zone.name = entry->d_name;
        zone.celsius = (raw > 1000 || raw < -1000) ? raw / 1000.0 : (double)raw;
        zones.push_back(zone);
    }
    closedir(dir);
    return zones;
}

struct DevfreqDevice {
    std::string name;
    std::string path;
    std::string governor;
    std::string current;
    std::string minimum;
    std::string maximum;
    std::string available;
    std::string availableGovernors;
    std::string status;
    std::string busyTime;
    std::string totalTime;
    std::string load;
    std::string target;
    std::string pollingInterval;
};

std::vector<DevfreqDevice> readDevfreqDevices() {
    std::vector<DevfreqDevice> devices;
    const char* root = "/sys/class/devfreq";
    DIR* dir = opendir(root);
    if (!dir) return devices;
    struct dirent* entry = NULL;
    while ((entry = readdir(dir)) != NULL) {
        if (entry->d_name[0] == '.') continue;
        DevfreqDevice item;
        item.name = entry->d_name;
        item.path = std::string(root) + "/" + entry->d_name;
        item.governor = readText(item.path + "/governor");
        item.current = readText(item.path + "/cur_freq");
        item.minimum = readText(item.path + "/min_freq");
        item.maximum = readText(item.path + "/max_freq");
        item.available = readText(item.path + "/available_frequencies");
        item.availableGovernors = readText(item.path + "/available_governors");
        item.status = readText(item.path + "/trans_stat");
        item.busyTime = readText(item.path + "/busy_time");
        item.totalTime = readText(item.path + "/total_time");
        item.load = readText(item.path + "/load");
        item.target = readText(item.path + "/target_freq");
        item.pollingInterval = readText(item.path + "/polling_interval");
        devices.push_back(item);
    }
    closedir(dir);
    std::sort(devices.begin(), devices.end(),
        [](const DevfreqDevice& a, const DevfreqDevice& b) { return a.name < b.name; });
    return devices;
}

void field(const char* label, const std::string& value);

std::string formatDevfreq(const std::string& raw) {
    if (raw.empty()) return "Nao exposto pelo kernel";
    char* end = NULL;
    const long long hz = std::strtoll(raw.c_str(), &end, 10);
    if (end == raw.c_str() || hz <= 0) return raw;
    char buffer[64];
    std::snprintf(buffer, sizeof(buffer), "%.0f MHz", hz / 1000000.0);
    return buffer;
}

std::string formatDevfreqList(const std::string& raw) {
    if (raw.empty()) return "Nao exposto pelo kernel";
    std::istringstream input(raw);
    std::ostringstream output;
    long long hz = 0;
    bool first = true;
    while (input >> hz) {
        if (!first) output << " | ";
        if (hz > 0)
            output << (hz / 1000000.0) << " MHz";
        else
            output << hz;
        first = false;
    }
    return first ? raw : output.str();
}

void gpuPage(const std::vector<DevfreqDevice>& devices) {
    field("DRIVER DRM / GPU", readText("/sys/kernel/debug/dri/0/name"));
    field("DRIVER ASSOCIADO AO DISPOSITIVO", readText("/sys/class/drm/card0/device/uevent"));
    if (devices.empty()) {
        field("DEVFREQ GPU", "Nenhum dispositivo encontrado em /sys/class/devfreq. Isso nao prova ausencia de Lima; indica que o kernel nao expoe um dispositivo devfreq nessa interface.");
    }
    for (size_t i = 0; i < devices.size(); ++i) {
        const DevfreqDevice& d = devices[i];
        ImGui::Separator();
        ImGui::Text("%s", d.name.c_str());
        field("GOVERNADOR", d.governor);
        field("FREQUENCIA ATUAL", formatDevfreq(d.current));
        field("LIMITE MINIMO", formatDevfreq(d.minimum));
        field("LIMITE MAXIMO", formatDevfreq(d.maximum));
        field("FREQUENCIAS DISPONIVEIS", formatDevfreqList(d.available));
        field("GOVERNADORES DISPONIVEIS", d.availableGovernors);
        field("FREQUENCIA ALVO (SE EXPOSTA)", formatDevfreq(d.target));
        field("INTERVALO DE AMOSTRAGEM (ms)", d.pollingInterval);
        field("TEMPO OCUPADO (SE EXPOSTO)", d.busyTime);
        field("TEMPO TOTAL (SE EXPOSTO)", d.totalTime);
        field("CARGA (SE EXPOSTA)", d.load);
        field("ESTATISTICAS DE TRANSICAO", d.status);
    }
    ImGui::Separator();
    ImGui::TextWrapped("MODO SOMENTE LEITURA: esta tela nao altera frequencia, governador, tensao ou Device Tree.");
}

std::string osName() {
    const std::string pretty = readText("/etc/os-release");
    std::istringstream lines(pretty);
    std::string line;
    while (std::getline(lines, line)) {
        if (line.find("PRETTY_NAME=") == 0) return trim(line.substr(12));
    }
    return "Linux embarcado";
}

void field(const char* label, const std::string& value) {
    ImGui::TextDisabled("%s", label);
    ImGui::TextWrapped("%s", value.empty() ? "Nao informado pelo kernel" : value.c_str());
    ImGui::Spacing();
}

void frequencyPage() {
    const std::string base = firstPolicyPath();
    field("POLITICA CPUFREQ", base.empty() ? "CPUFreq nao exposto pelo kernel" : base);
    field("DRIVER CPUFREQ", policyValue("scaling_driver"));
    field("GOVERNADOR ATUAL", policyValue("scaling_governor"));
    field("GOVERNADORES DISPONIVEIS", policyValue("scaling_available_governors"));
    field("FREQUENCIA ATUAL (CPU0/POLICY)", base.empty() ? "" : formatMHz(base + "/scaling_cur_freq"));
    field("FREQUENCIA REPORTADA PELO HARDWARE", base.empty() ? "" : formatMHz(base + "/cpuinfo_cur_freq"));
    field("LIMITE MINIMO DA POLITICA", base.empty() ? "" : formatMHz(base + "/scaling_min_freq"));
    field("LIMITE MAXIMO DA POLITICA", base.empty() ? "" : formatMHz(base + "/scaling_max_freq"));
    field("MAXIMO DO HARDWARE/KERNEL", base.empty() ? "" : formatMHz(base + "/cpuinfo_max_freq"));
    field("FREQUENCIAS ANUNCIADAS", frequencyList());
    ImGui::Separator();
    ImGui::TextWrapped("MODO SOMENTE LEITURA: esta versao nao escreve em sysfs, nao troca governador e nao modifica limites.");
}

void thermalPage(const std::vector<ThermalZone>& zones) {
    if (zones.empty()) {
        field("SENSORES", "O kernel nao expos sensores em /sys/class/thermal/thermal_zone*.");
        return;
    }
    for (size_t i = 0; i < zones.size(); ++i) {
        char value[64];
        std::snprintf(value, sizeof(value), "%.1f C", zones[i].celsius);
        field(zones[i].name.c_str(), value);
    }
    ImGui::Separator();
    ImGui::TextWrapped("A identificacao do sensor deve ser confirmada antes de definir limites de parada para testes de carga.");
}

void cpuPage(const CpuUsage& usage) {
    char percent[32];
    std::snprintf(percent, sizeof(percent), "%.1f %%", usage.value());
    field("IDENTIFICACAO DO HARDWARE", cpuField("Hardware"));
    field("PROCESSADOR", cpuField("Processor"));
    field("IMPLEMENTER / PART", cpuField("CPU implementer") + " / " + cpuField("CPU part"));
    field("NUCLEOS LOGICOS", std::to_string(cpuCount()));
    field("UTILIZACAO AGREGADA", percent);
    field("ARQUITETURA", cpuField("CPU architecture"));
}

void systemPage() {
    struct utsname info;
    if (uname(&info) == 0) {
        field("KERNEL", std::string(info.sysname) + " " + info.release);
        field("ARQUITETURA DO SISTEMA", info.machine);
    }
    field("DISTRIBUICAO", osName());
    field("DEVICE TREE MODEL", readText("/sys/firmware/devicetree/base/model"));
    field("DEVICE TREE COMPATIBLE", readText("/sys/firmware/devicetree/base/compatible"));
    field("BOOT / KERNEL CMDLINE", readText("/proc/cmdline"));
}


void reportSection(std::ofstream& out, const std::string& title,
                   const std::string& path) {
    out << "\n=== " << title << " ===\n";
    std::ifstream in(path.c_str(), std::ios::in | std::ios::binary);
    if (!in) { out << "Nao disponivel: " << path << "\n"; return; }
    std::string line;
    while (std::getline(in, line)) {
        for (size_t i = 0; i < line.size(); ++i)
            if (line[i] == '\0') line[i] = ' ';
        out << line << "\n";
    }
}

void reportDirectory(std::ofstream& out, const std::string& root,
                     const std::vector<std::string>& files) {
    DIR* dir = opendir(root.c_str());
    if (!dir) {
        out << "\nNao disponivel: " << root << "\n";
        return;
    }
    struct dirent* entry = NULL;
    while ((entry = readdir(dir)) != NULL) {
        if (entry->d_name[0] == '.') continue;
        const std::string base = root + "/" + entry->d_name;
        for (size_t i = 0; i < files.size(); ++i) {
            const std::string path = base + "/" + files[i];
            if (access(path.c_str(), R_OK) == 0)
                reportSection(out, path, path);
        }
    }
    closedir(dir);
}

bool containsToken(const std::string& value, const char* token) {
    return value.find(token) != std::string::npos;
}

bool relevantDeviceTreeProperty(const std::string& name) {
    return name == "operating-points-v2" ||
           name == "opp-hz" ||
           name == "opp-microvolt" ||
           name == "opp-microvolt-L1" ||
           name == "clock-names" ||
           name == "clocks" ||
           name == "assigned-clocks" ||
           name == "assigned-clock-rates" ||
           name == "power-domains" ||
           name == "resets" ||
           name == "mali-supply" ||
           name == "vdd-gpu-supply" ||
           name == "gpu-supply" ||
           name == "vdd-supply" ||
           name == "regulator-name" ||
           name == "regulator-min-microvolt" ||
           name == "regulator-max-microvolt" ||
           name == "phandle" ||
           name == "compatible" ||
           name == "status";
}

void reportDeviceTreeNode(std::ofstream& out, const std::string& path,
                          const std::string& relative, unsigned int depth,
                          bool relevantParent) {
    if (depth > 8) return;
    DIR* dir = opendir(path.c_str());
    if (!dir) return;
    struct dirent* entry = NULL;
    while ((entry = readdir(dir)) != NULL) {
        if (entry->d_name[0] == '.') continue;
        const std::string name(entry->d_name);
        const std::string child = path + "/" + name;
        const std::string childRelative = relative.empty() ? name : relative + "/" + name;
        struct stat st;
        if (stat(child.c_str(), &st) != 0) continue;
        if (S_ISDIR(st.st_mode)) {
            const bool relevant = relevantParent ||
                containsToken(name, "gpu") ||
                containsToken(name, "opp") ||
                containsToken(name, "regulator") ||
                containsToken(name, "clock");
            reportDeviceTreeNode(out, child, childRelative, depth + 1, relevant);
            continue;
        }
        if (!relevantParent && !relevantDeviceTreeProperty(name)) continue;
        std::ifstream property(child.c_str(), std::ios::in | std::ios::binary);
        if (!property) continue;
        unsigned char bytes[128];
        property.read(reinterpret_cast<char*>(bytes), sizeof(bytes));
        const std::streamsize count = property.gcount();
        if (count <= 0) continue;
        out << childRelative << " [hex]";
        for (std::streamsize i = 0; i < count; ++i)
            out << " " << std::hex << std::setw(2) << std::setfill('0')
                << static_cast<unsigned int>(bytes[i]);
        out << std::dec << std::setfill(' ') << "\n";
        if (count == static_cast<std::streamsize>(sizeof(bytes)))
            out << "  [truncated at 128 bytes]\n";
    }
    closedir(dir);
}

void reportDeviceTreeGpuProperties(std::ofstream& out) {
    out << "\n=== DEVICE TREE GPU / OPP / REGULATOR / CLOCK PROPERTIES (HEX) ===\n";
    const std::string root = "/sys/firmware/devicetree/base";
    if (access(root.c_str(), R_OK) != 0) {
        out << "Device Tree nao acessivel.\n";
        return;
    }
    reportDeviceTreeNode(out, root, "", 0, false);
}

std::string generateDiagnosticReport() {
    const char* homeEnv = std::getenv("HOME");
    std::string directory = (homeEnv && homeEnv[0]) ? homeEnv : "/tmp";
    if (access(directory.c_str(), W_OK) != 0) directory = "/tmp";

    const std::time_t now = std::time(NULL);
    struct tm localTime;
    char stamp[64];
    std::string clockNote = "relogio do sistema aparentemente valido";
    const bool haveLocalTime = localtime_r(&now, &localTime) != NULL;
    if (haveLocalTime && localTime.tm_year + 1900 >= 2020) {
        std::strftime(stamp, sizeof(stamp), "%Y%m%d-%H%M%S", &localTime);
    } else {
        std::string uptime = readText("/proc/uptime");
        const std::string::size_type dot = uptime.find('.');
        if (dot != std::string::npos) uptime = uptime.substr(0, dot);
        if (uptime.empty()) uptime = "desconhecido";
        std::snprintf(stamp, sizeof(stamp), "clock-unset-uptime-%s", uptime.c_str());
        clockNote = "RELOGIO DO SISTEMA NAO AJUSTADO; identificador baseado no uptime, nao em data civil";
    }

    const std::string path = directory + "/a33-oc-report-" + stamp + ".txt";
    std::ofstream out(path.c_str());
    if (!out) return "";

    struct utsname info;
    out << "A33 PERFORMANCE MANAGER - RELATORIO TECNICO\n";
    out << "Gerado em: " << stamp << "\n";
    out << "Relogio: " << clockNote << "\n";
    out << "Modo: SOMENTE LEITURA\n";
    if (uname(&info) == 0)
        out << "Sistema: " << info.sysname << " " << info.release
            << " " << info.machine << "\n";

    reportSection(out, "CPUINFO", "/proc/cpuinfo");
    reportSection(out, "CMDLINE DO KERNEL", "/proc/cmdline");
    reportSection(out, "MEMORIA", "/proc/meminfo");
    reportSection(out, "GOVERNADORES E FREQUENCIAS - POLICY", 
                  "/sys/devices/system/cpu/cpufreq/policy0/scaling_available_frequencies");
    reportDirectory(out, "/sys/devices/system/cpu/cpufreq", {
        "scaling_driver", "affected_cpus", "related_cpus", "scaling_governor",
        "scaling_available_governors", "scaling_cur_freq", "cpuinfo_cur_freq",
        "scaling_min_freq", "scaling_max_freq", "cpuinfo_min_freq",
        "cpuinfo_max_freq", "scaling_available_frequencies"
    });
    reportDirectory(out, "/sys/class/thermal", {"type", "temp", "mode", "policy"});
    reportDirectory(out, "/sys/class/devfreq", {
        "name", "governor", "cur_freq", "min_freq", "max_freq",
        "available_frequencies", "available_governors", "polling_interval",
        "target_freq", "busy_time", "total_time", "load", "utilization", "trans_stat", "uevent"
    });
    reportSection(out, "DRM GPU NAME", "/sys/kernel/debug/dri/0/name");
    reportSection(out, "DRM CARD0 DEVICE", "/sys/class/drm/card0/device/uevent");
    reportDirectory(out, "/sys/class/regulator", {
        "name", "regulator_name", "min_microvolt", "max_microvolt",
        "microvolts", "state", "status"
    });
    reportSection(out, "DEVICE TREE MODEL", "/sys/firmware/devicetree/base/model");
    reportSection(out, "DEVICE TREE COMPATIBLE", "/sys/firmware/devicetree/base/compatible");
    reportDeviceTreeGpuProperties(out);
    reportSection(out, "DRM / GPU", "/sys/kernel/debug/dri/0/name");
    reportSection(out, "CLOCK SUMMARY (DEBUGFS)", "/sys/kernel/debug/clk/clk_summary");
    reportSection(out, "DRIVER GPU", "/sys/class/drm/card0/device/uevent");
    reportSection(out, "VERSAO KERNEL (PROC VERSION)", "/proc/version");
    const std::string benchmarkPath = readText("/home/player/.local/share/a33-performance-manager/last-benchmark.txt");
    if (!benchmarkPath.empty())
        reportSection(out, "ULTIMO BENCHMARK - RESUMO", benchmarkPath);
    else
        out << "\n=== ULTIMO BENCHMARK ===\nNenhum benchmark executado.\n";
    const std::string shaderLogPath = readText("/home/player/.local/share/a33-performance-manager/last-shader-diagnostic.txt");
    out << "\n=== ULTIMO DIAGNOSTICO DE SHADERS ===\n";
    out << (shaderLogPath.empty() ? "Nenhuma captura executada." : shaderLogPath) << "\n";
    out << "\n=== FIM DO RELATORIO ===\n";
    out.close();
    return path;
}

std::string readPreview(const std::string& path, size_t limit) {
    std::ifstream file(path.c_str(), std::ios::in | std::ios::binary);
    if (!file) return "";
    std::string data;
    data.resize(limit);
    file.read(&data[0], (std::streamsize)limit);
    data.resize((size_t)file.gcount());
    return trim(data);
}

bool launchExternalScript(const char* scriptName) {
    const std::string path = std::string("/home/player/.local/share/a33-performance-manager/") + scriptName;
    if (access(path.c_str(), X_OK) != 0) return false;
    const pid_t child = fork();
    if (child < 0) return false;
    if (child == 0) {
        setsid();
        for (int fd = 0; fd < 256; ++fd) close(fd);
        sleep(2);
        execl("/bin/sh", "sh", path.c_str(), (char*)NULL);
        _exit(127);
    }
    return true;
}

void benchmarkPage(bool& running) {
    ImGui::TextWrapped("Benchmark OpenGL ES 2.0 / Lima usando EGL surfaceless e renderizacao off-screen. O aplicativo sera fechado temporariamente para isolar a carga; o teste nao usa o controlador de display. Ao terminar, ele sera aberto novamente.");
    ImGui::Spacing();
    if (ImGui::Button("EXECUTAR BENCHMARK 3 VEZES", ImVec2(-1, 42))) {
        if (launchExternalScript("run-glmark2-benchmark.sh"))
            running = false;
        else
            ImGui::OpenPopup("benchmark_start_error");
    }
    if (ImGui::BeginPopup("benchmark_start_error")) {
        ImGui::TextWrapped("Nao foi possivel iniciar o script do benchmark. Verifique se o pacote completo foi instalado.");
        ImGui::EndPopup();
    }
    ImGui::Separator();
    const std::string marker = readText("/home/player/.local/share/a33-performance-manager/last-benchmark.txt");
    field("ULTIMO RESULTADO", marker.empty() ? "Nenhum benchmark registrado." : marker);
    const std::string summary = marker.empty() ? "" : readPreview(marker, 4096);
    if (!summary.empty()) {
        ImGui::BeginChild("benchmark_summary", ImVec2(0, 112), true);
        ImGui::TextWrapped("%s", summary.c_str());
        ImGui::EndChild();
    }
    ImGui::TextWrapped("Cada rodada usa FBO off-screen de 640x480. So aceitamos uma nota se GL_RENDERER identificar Lima/Mali-4xx; tres rodadas validas criam ou atualizam a comparacao da baseline.");
}

void shaderPage(bool& running) {
    ImGui::TextWrapped("Laboratorio de diagnostico do compilador de shaders Mesa Lima. Nenhuma flag de depuracao e ativada no uso normal.");
    ImGui::Separator();
    field("LIMA_DEBUG=gp", "Registra o resultado do compilador de shaders do Geometry Processor.");
    field("LIMA_DEBUG=pp", "Registra o resultado do compilador de shaders do Pixel Processor.");
    field("LIMA_DEBUG=shaderdb", "Registra informacoes dos shaders para analise de shader-db.");
    field("LIMA_DEBUG=diskcache", "Registra diagnosticos do cache de shaders.");
    field("LIMA_DEBUG=dump", "Gera lima.dump com comandos enviados a GPU; pode produzir arquivos grandes.");
    field("LIMA_PPIR_FORCE_SPILLING=1", "Opcao experimental de desenvolvimento para forcar spilling no PPIR. Nao e uma opcao de desempenho para uso normal.");
    ImGui::Separator();
    if (ImGui::Button("CAPTURAR LOG GP / PP / SHADERDB", ImVec2(-1, 42))) {
        if (launchExternalScript("run-lima-shader-diagnostics.sh"))
            running = false;
        else
            ImGui::OpenPopup("shader_start_error");
    }
    if (ImGui::BeginPopup("shader_start_error")) {
        ImGui::TextWrapped("Nao foi possivel iniciar o script de diagnostico. Verifique se o pacote completo foi instalado.");
        ImGui::EndPopup();
    }
    const std::string marker = readText("/home/player/.local/share/a33-performance-manager/last-shader-diagnostic.txt");
    field("ULTIMO LOG", marker.empty() ? "Nenhum log de shaders registrado." : marker);
    const std::string logPath = readText("/home/player/.local/share/a33-performance-manager/last-shader-diagnostic.txt");
    const std::string logPreview = logPath.empty() ? "" : readPreview(logPath, 2500);
    if (!logPreview.empty()) {
        ImGui::BeginChild("shader_log_preview", ImVec2(0, 95), true);
        ImGui::TextWrapped("%s", logPreview.c_str());
        ImGui::EndChild();
    }
    ImGui::TextWrapped("A captura executa uma rodada off-screen com flags de depuracao, salva a saida completa em HOME e reabre o aplicativo. A captura e para diagnostico, nao altera nem recompila o Mesa.");
}

void style() {
    ImGui::StyleColorsDark();
    ImGuiStyle& s = ImGui::GetStyle();
    s.WindowRounding = 0.0f;
    s.FrameRounding = 5.0f;
    s.ChildRounding = 5.0f;
    s.WindowPadding = ImVec2(11, 9);
    s.ItemSpacing = ImVec2(7, 5);
    s.FramePadding = ImVec2(7, 4);
}

} // namespace

int main(int, char**) {
    if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_GAMECONTROLLER) != 0) return 1;

    SDL_Window* window = SDL_CreateWindow(
        "A33 Performance Manager", SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED,
        640, 480, SDL_WINDOW_SHOWN | SDL_WINDOW_ALLOW_HIGHDPI);
    if (!window) {
        SDL_Quit();
        return 2;
    }

    SDL_Renderer* renderer = SDL_CreateRenderer(
        window, -1, SDL_RENDERER_PRESENTVSYNC | SDL_RENDERER_ACCELERATED);
    if (!renderer) renderer = SDL_CreateRenderer(window, -1, SDL_RENDERER_PRESENTVSYNC);
    if (!renderer) {
        SDL_DestroyWindow(window);
        SDL_Quit();
        return 3;
    }

    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGuiIO& io = ImGui::GetIO();
    io.ConfigFlags |= ImGuiConfigFlags_NavEnableKeyboard;
    io.ConfigFlags |= ImGuiConfigFlags_NavEnableGamepad;
    style();

    if (!ImGui_ImplSDL2_InitForSDLRenderer(window, renderer) ||
        !ImGui_ImplSDLRenderer2_Init(renderer)) {
        ImGui::DestroyContext();
        SDL_DestroyRenderer(renderer);
        SDL_DestroyWindow(window);
        SDL_Quit();
        return 4;
    }

    CpuUsage cpu;
    std::vector<ThermalZone> zones = readThermalZones();
    std::vector<DevfreqDevice> devfreqDevices = readDevfreqDevices();
    Uint32 lastRefresh = 0;
    std::string reportStatus = "Nenhum relatorio gerado nesta sessao.";
    bool running = true;

    while (running) {
        SDL_Event event;
        while (SDL_PollEvent(&event)) {
            ImGui_ImplSDL2_ProcessEvent(&event);
            if (event.type == SDL_QUIT) running = false;
            if (event.type == SDL_KEYDOWN && event.key.keysym.sym == SDLK_ESCAPE)
                running = false;
        }

        const Uint32 now = SDL_GetTicks();
        if (now - lastRefresh >= 1000) {
            cpu.update();
            zones = readThermalZones();
            devfreqDevices = readDevfreqDevices();
            lastRefresh = now;
        }

        ImGui_ImplSDLRenderer2_NewFrame();
        ImGui_ImplSDL2_NewFrame();
        ImGui::NewFrame();

        ImGui::SetNextWindowPos(ImVec2(0, 0), ImGuiCond_Always);
        ImGui::SetNextWindowSize(io.DisplaySize, ImGuiCond_Always);
        const ImGuiWindowFlags flags =
            ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove |
            ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_NoBringToFrontOnFocus;

        ImGui::Begin("A33 Performance Manager", NULL, flags);
        ImGui::Text("A33 PERFORMANCE MANAGER");
        ImGui::SameLine();
        ImGui::TextDisabled("| MONITOR DE HARDWARE");
        ImGui::Separator();
        ImGui::TextWrapped("Estado: monitoramento CPU/GPU somente leitura. Ajustes de clock e tensao permanecem bloqueados.");
        ImGui::Separator();

        if (ImGui::BeginTabBar("a33pm_tabs", ImGuiTabBarFlags_FittingPolicyScroll)) {
            if (ImGui::BeginTabItem("Resumo")) {
                field("CPU", "Allwinner A33 / ARM Cortex-A7 (identificacao detalhada abaixo)");
                field("FREQUENCIA ATUAL", formatMHz(firstPolicyPath() + "/scaling_cur_freq"));
                field("GOVERNADOR", policyValue("scaling_governor"));
                char temp[32];
                std::string tempValue = zones.empty() ? "Nao informado" : "Ver aba Termica";
                if (!zones.empty()) {
                    std::snprintf(temp, sizeof(temp), "%.1f C", zones[0].celsius);
                    tempValue = temp;
                }
                field("TEMPERATURA", tempValue);
                field("UTILIZACAO CPU", std::to_string((int)cpu.value()) + " %");
                ImGui::EndTabItem();
            }
            if (ImGui::BeginTabItem("CPU")) {
                cpuPage(cpu);
                ImGui::EndTabItem();
            }
            if (ImGui::BeginTabItem("CPUFreq")) {
                frequencyPage();
                ImGui::EndTabItem();
            }
            if (ImGui::BeginTabItem("GPU")) {
                gpuPage(devfreqDevices);
                ImGui::EndTabItem();
            }
            if (ImGui::BeginTabItem("Benchmark")) {
                benchmarkPage(running);
                ImGui::EndTabItem();
            }
            if (ImGui::BeginTabItem("Shaders")) {
                shaderPage(running);
                ImGui::EndTabItem();
            }
            if (ImGui::BeginTabItem("Termica")) {
                thermalPage(zones);
                ImGui::EndTabItem();
            }
            if (ImGui::BeginTabItem("Relatorio")) {
                ImGui::TextWrapped("Gera um arquivo com CPU, CPUFreq, temperatura, reguladores, Device Tree e informacoes do kernel.");
                ImGui::Spacing();
                if (ImGui::Button("GERAR RELATORIO TECNICO", ImVec2(-1, 42))) {
                    const std::string generated = generateDiagnosticReport();
                    reportStatus = generated.empty()
                        ? "ERRO: nao foi possivel gravar o relatorio. Verifique o espaco e a permissao da pasta HOME."
                        : "Relatorio salvo em: " + generated;
                }
                ImGui::Separator();
                ImGui::TextWrapped("%s", reportStatus.c_str());
                ImGui::Spacing();
                ImGui::TextWrapped("A coleta e somente de leitura. Nenhuma frequencia, tensao, governor, kernel ou configuracao sera alterada.");
                ImGui::EndTabItem();
            }
            if (ImGui::BeginTabItem("Sistema")) {
                systemPage();
                ImGui::EndTabItem();
            }
            ImGui::EndTabBar();
        }

        ImGui::Separator();
        ImGui::TextDisabled("A33PM | Benchmark e diagnosticos isolados | Sem alteracoes de frequencia, tensao ou Device Tree");
        ImGui::End();

        ImGui::Render();
        SDL_SetRenderDrawColor(renderer, 19, 22, 27, 255);
        SDL_RenderClear(renderer);
        ImGui_ImplSDLRenderer2_RenderDrawData(ImGui::GetDrawData(), renderer);
        SDL_RenderPresent(renderer);
        SDL_Delay(10);
    }

    ImGui_ImplSDLRenderer2_Shutdown();
    ImGui_ImplSDL2_Shutdown();
    ImGui::DestroyContext();
    SDL_DestroyRenderer(renderer);
    SDL_DestroyWindow(window);
    SDL_Quit();
    return 0;
}
