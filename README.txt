Структура проекта:
- project_metrics.pl            -- точка входа
- lib/StaticAnalysis/App.pm    -- orchestration
- lib/StaticAnalysis/ProjectAnalyzer.pm
- lib/StaticAnalysis/DependencyResolver.pm
- lib/StaticAnalysis/Preprocessor.pm
- lib/StaticAnalysis/Metrics.pm
- lib/StaticAnalysis/ReportWriter.pm
- lib/StaticAnalysis/DotWriter.pm
- lib/StaticAnalysis/Util.pm

Запуск:
perl project_metrics.pl <путь_к_главному_файлу.pl>

Пример:
perl project_metrics.pl "d:\PSU\senior year\network programming\Source\Static Code Analysis\examples\SimpleCalc\bin\calc.pl"

После запуска будут созданы:
- report.txt
- modules_tree.dot

Построение изображения дерева через Graphviz:
dot -Tpng modules_tree.dot -o modules_tree.png
