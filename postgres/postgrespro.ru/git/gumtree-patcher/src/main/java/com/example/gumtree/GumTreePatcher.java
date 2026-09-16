package com.example.gumtree;

import com.github.gumtreediff.actions.EditScript;
import com.github.gumtreediff.actions.model.*;
import com.github.gumtreediff.gen.TreeGenerators;
import com.github.gumtreediff.gen.treesitterng.CTreeSitterNgTreeGenerator;
import com.github.gumtreediff.tree.Tree;
import com.github.gumtreediff.tree.TreeContext;
import com.github.gumtreediff.tree.Type;
import com.github.gumtreediff.tree.TypeSet;
import org.w3c.dom.*;

import javax.xml.parsers.DocumentBuilder;
import javax.xml.parsers.DocumentBuilderFactory;
import java.io.File;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class GumTreePatcher {

    public static void main(String[] args) {
        if (args.length < 3) {
            System.out.println("Использование: java -jar app.jar <исходный_файл.c> <patch.xml> <выходной_файл.c>");
            System.exit(1);
        }

        String srcPath = args[0];
        String xmlPath = args[1];
        String outPath = args[2];

        System.out.printf("Begin : %s\n", srcPath);

        try {
             CTreeSitterNgTreeGenerator generator = new CTreeSitterNgTreeGenerator();
             TreeContext context = generator.generateFrom().file(srcPath);
             Tree rootNode = context.getRoot();
             System.out.println("Root: " + rootNode.getType());
          //  Tree rootNode = context.getRoot();

            // 2. Парсинг XML документа с действиями
            File xmlFile = new File(xmlPath);
            DocumentBuilderFactory dbFactory = DocumentBuilderFactory.newInstance();
            DocumentBuilder dBuilder = dbFactory.newDocumentBuilder();
            Document doc = dBuilder.parse(xmlFile);
            doc.getDocumentElement().normalize();

            NodeList actions = doc.getDocumentElement().getChildNodes();
            EditScript script = new EditScript();

            for (int i = 0; i < actions.getLength(); i++) {
                Node actionNode = actions.item(i);
                if (actionNode.getNodeType() != Node.ELEMENT_NODE) continue;

                Element element = (Element) actionNode;
                String tagName = element.getTagName();

                if ("update-node".equals(tagName)) {
                    int[] coords = parseCoords(element.getAttribute("tree"));
                    String label = element.getAttribute("label");
                    Tree target = findNode(rootNode, coords[0], coords[1]);
                    if (target != null) script.add(new Update(target, label));

                } else if ("delete-node".equals(tagName) || "delete-tree".equals(tagName)) {
                    int[] coords = parseCoords(element.getAttribute("tree"));
                    Tree target = findNode(rootNode, coords[0], coords[1]);
                    if (target != null) script.add(new Delete(target));

                } else if ("insert-node".equals(tagName) || "insert-tree".equals(tagName)) {
                    int[] pCoords = parseCoords(element.getAttribute("parent"));
                    String posAttr = element.getAttribute("at").isEmpty() ? element.getAttribute("position") : element.getAttribute("at");
                    int position = Integer.parseInt(posAttr.isEmpty() ? "0" : posAttr);
                    String treeAttr = element.getAttribute("tree");

                    Tree parent = findNode(rootNode, pCoords[0], pCoords[1]);
                    if (parent != null) {
                        String typeName = treeAttr.split(" ")[0];
                        String label = extractLabel(treeAttr);

                        // v4.0.0
                        // Type nodeType = null;
                        //com.github.gumtreediff.tree.Type nodeType = Type.fromName(typeName);;
                        com.github.gumtreediff.tree.Type nodeType = TypeSet.type(typeName);

                        // Метод createTree принимает ровно два аргумента в v4.0.0
                        Tree newChild = context.createTree(nodeType, label);
                        script.add(new Insert(newChild, parent, position));
                    }

                } else if ("move-tree".equals(tagName)) {
                    int[] coords = parseCoords(element.getAttribute("tree"));
                    int[] pCoords = parseCoords(element.getAttribute("parent"));
                    String posAttr = element.getAttribute("at").isEmpty() ? element.getAttribute("position") : element.getAttribute("at");
                    int position = Integer.parseInt(posAttr.isEmpty() ? "0" : posAttr);

                    Tree target = findNode(rootNode, coords[0], coords[1]);
                    Tree parent = findNode(rootNode, pCoords[0], pCoords[1]);
                    if (target != null && parent != null) {
                        script.add(new Move(target, parent, position));
                    }
                }
            }

            // 3. Накатываем действия на коллекцию нод дерева в памяти
            for (Action action : script) {
                if (action instanceof Update) {
                    Update u = (Update) action;
                    u.getNode().setLabel(u.getValue());
                } else if (action instanceof Delete) {
                    Delete d = (Delete) action;
                    if (d.getNode().getParent() != null) {
                        d.getNode().getParent().getChildren().remove(d.getNode());
                    }
                } else if (action instanceof Insert) {
                    Insert ins = (Insert) action;
                    ins.getParent().getChildren().add(ins.getPosition(), ins.getNode());
                } else if (action instanceof Move) {
                    Move m = (Move) action;
                    if (m.getNode().getParent() != null) {
                        m.getNode().getParent().getChildren().remove(m.getNode());
                    }
                    m.getParent().getChildren().add(m.getPosition(), m.getNode());
                }
            }

            // 4. Преобразуем измененное дерево обратно в текстовый код
            //String resultSource = context.getRoot().toTreeString();
            //Files.write(Paths.get(outPath), resultSource.getBytes());
//                         // 4. Преобразуем измененное дерево обратно в текстовый код Си
//                         // Читаем исходный файл в буфер байт (чтобы смещения [start, end] совпадали идеально)
//                         byte[] sourceBytes = Files.readAllBytes(Paths.get(srcPath));
//                         String sourceText = new String(sourceBytes, java.nio.charset.StandardCharsets.UTF_8);
//
//                         // Будем собирать результирующий текст на основе оригинального текста
//                         // Но чтобы при множественных вставках/удалениях не плыли абсолютные координаты,
//                         // мы отсортируем наши действия в скрипте ОТ КОНЦА ФАЙЛА К НАЧАЛУ (по убыванию getPos()).
//                         java.util.List<Action> sortedActions = new java.util.ArrayList<>();
//                         for (Action action : script) {
//                             sortedActions.add(action);
//                         }
//
//                         // Сортируем действия по убыванию позиции оригинального узла
//                         sortedActions.sort((a1, a2) -> Integer.compare(a2.getNode().getPos(), a1.getNode().getPos()));
//
//                         StringBuilder sb = new StringBuilder(sourceText);
//
//                         for (Action action : sortedActions) {
//                             Tree node = action.getNode();
//                             int start = node.getPos();
//                             int end = start + node.getLength();
//
//                             if (action instanceof Update) {
//                                 Update u = (Update) action;
//                                 // Заменяем текст старой ноды на её новый label
//                                 sb.replace(start, end, u.getValue());
//
//                             } else if (action instanceof Delete) {
//                                 // Удаление — это замена текста ноды на пустую строку
//                                 sb.replace(start, end, "");
//
//                             } else if (action instanceof Insert) {
//                                 Insert ins = (Insert) action;
//                                 // Вставка текста новой ноды. Поскольку координаты новой ноды относительны,
//                                 // мы вставляем её в позицию родительского элемента с учётом индекса 'at'
//                                 int insertPos = ins.getParent().getPos();
//
//                                 // Если вставляем не в начало родителя, смещаем позицию к концу родителя
//                                 if (ins.getPosition() > 0 && !ins.getParent().getChildren().isEmpty()) {
//                                     int childIdx = Math.min(ins.getPosition() - 1, ins.getParent().getChildren().size() - 1);
//                                     Tree prevChild = ins.getParent().getChildren().get(childIdx);
//                                     insertPos = prevChild.getPos() + prevChild.getLength();
//                                 } else {
//                                     insertPos = ins.getParent().getPos() + 1; // Сразу после открывающей скобки/начала родителя
//                                 }
//
//                                 // Добавляем точку с запятой и перенос для красоты, если это выражение
//                                 String textToInsert = ins.getNode().getLabel();
//                                 if (!textToInsert.endsWith(";") && !textToInsert.endsWith("}")) {
//                                     textToInsert += ";\n    ";
//                                 } else {
//                                     textToInsert += "\n    ";
//                                 }
//
//                                 sb.insert(insertPos, textToInsert);
//
//                             } else if (action instanceof Move) {
//                                 Move m = (Move) action;
//                                 // Перемещение состоит из двух шагов:
//                                 // 1. Вырезаем текст из старого места
//                                 String movingText = sourceText.substring(start, end);
//                                 sb.replace(start, end, "");
//
//                                 // 2. Вставляем текст в новое место родителя
//                                 int insertPos = m.getParent().getPos() + 1;
//                                 if (m.getPosition() > 0 && !m.getParent().getChildren().isEmpty()) {
//                                     int childIdx = Math.min(m.getPosition() - 1, m.getParent().getChildren().size() - 1);
//                                     Tree prevChild = m.getParent().getChildren().get(childIdx);
//                                     insertPos = prevChild.getPos() + prevChild.getLength();
//                                 }
//                                 sb.insert(insertPos, movingText);
//                             }
//                         }
//
                        // Записываем чистый, восстановленный и модифицированный код Си в файл!
 //                       Files.write(Paths.get(outPath), sb.toString().getBytes(java.nio.charset.StandardCharsets.UTF_8));
            // 4. Преобразуем измененное дерево обратно в текстовый код Си
            byte[] sourceBytes = Files.readAllBytes(Paths.get(srcPath));
            String sourceText = new String(sourceBytes, java.nio.charset.StandardCharsets.UTF_8);

            // Описываем атомарную операцию над текстовым символом
            class TextChange {
                int pos;
                int type; // 1 = Замена/Удаление, 2 = Вставка
                int length;
                String text;
                int priority;

                TextChange(int pos, int type, int length, String text, int priority) {
                    this.pos = pos;
                    this.type = type;
                    this.length = length;
                    this.text = text;
                    this.priority = priority;
                }
            }

            java.util.List<TextChange> changes = new java.util.ArrayList<>();

            for (Action action : script) {
                Tree node = action.getNode();

                if (action instanceof Update) {
                    Update u = (Update) action;
                    if (node.getPos() >= 0) {
                        changes.add(new TextChange(node.getPos(), 1, node.getLength(), u.getValue(), 0));
                    }
                }
                else if (action instanceof Delete) {
                    if (node.getPos() >= 0) {
                        changes.add(new TextChange(node.getPos(), 1, node.getLength(), "", 0));
                    }
                }
                else if (action instanceof Insert) {
                    Insert ins = (Insert) action;
                    Tree parent = ins.getParent();
                    int insertPos = parent.getPos();
                    int at = ins.getPosition();

                    // Рассчитываем точную позицию вставки строго по границам оригинальных дочерних узлов
                    if (at > 0 && parent.getChildren() != null && parent.getChildren().size() > 0) {
                        int idx = Math.min(at - 1, parent.getChildren().size() - 1);
                        Tree prevChild = parent.getChildren().get(idx);
                        insertPos = prevChild.getPos() + prevChild.getLength();
                    } else {
                        // Если вставляем на позицию 0/1 внутрь compound_statement, сдвигаемся за символ '{'
                        if (parent.getType().name.contains("statement") || parent.getType().name.contains("compound")) {
                            insertPos = parent.getPos() + 1;
                        } else {
                            insertPos = parent.getPos();
                        }
                    }

                    String label = ins.getNode().getLabel();
                    if (label == null || label.isEmpty()) {
                        label = ins.getNode().getType().name;
                    }

                    // Форматируем новые внедряемые ноды
                    String formattedText = label;
                    if (!formattedText.endsWith(";") && !formattedText.endsWith("}") && !formattedText.contains("\n")) {
                        if (formattedText.equals("declaration")) {
                            formattedText = "\n\t\t\t"; // Отступ для будущих поднод
                        } else {
                            formattedText += ";\n\t\t\t";
                        }
                    } else {
                        formattedText += "\n\t\t\t";
                    }

                    changes.add(new TextChange(insertPos, 2, 0, formattedText, at));
                }
                else if (action instanceof Move) {
                    Move m = (Move) action;
                    if (node.getPos() >= 0) {
                        // Вырезаем текст оригинальной ноды
                        String movingText = sourceText.substring(node.getPos(), node.getPos() + node.getLength());
                        changes.add(new TextChange(node.getPos(), 1, node.getLength(), "", 0));

                        Tree parent = m.getParent();
                        int insertPos = parent.getPos() + 1;
                        int at = m.getPosition();

                        if (at > 0 && parent.getChildren() != null && parent.getChildren().size() > 0) {
                            int idx = Math.min(at - 1, parent.getChildren().size() - 1);
                            Tree prevChild = parent.getChildren().get(idx);
                            insertPos = prevChild.getPos() + prevChild.getLength();
                        }
                        changes.add(new TextChange(insertPos, 2, 0, "\n\t\t\t" + movingText, at));
                    }
                }
            }

            // Идеальная многофакторная сортировка операций:
            // 1. Позиция (pos) — строго от конца файла к началу (убывание).
            // 2. Тип (type) — сначала обрабатываем вставки (2), затем удаления/замены (1), чтобы не затирать новые данные.
            // 3. Приоритет (priority/at) — внутри одной точки вставки сначала идет больший 'at', меньший встает над ним.
            changes.sort((c1, c2) -> {
                if (c2.pos != c1.pos) {
                    return Integer.compare(c2.pos, c1.pos);
                }
                if (c2.type != c1.type) {
                    return Integer.compare(c2.type, c1.type); // Вставки вперед
                }
                return Integer.compare(c2.priority, c1.priority);
            });

            // Посимвольная сборка кода через StringBuilder
            StringBuilder sb = new StringBuilder(sourceText);
            for (TextChange change : changes) {
                int start = Math.max(0, Math.min(change.pos, sb.length()));

                if (change.type == 1) { // Замена или удаление
                    int end = Math.max(start, Math.min(start + change.length, sb.length()));
                    sb.replace(start, end, change.text);
                } else if (change.type == 2) { // Вставка новой строки
                    sb.insert(start, change.text);
                }
            }

            // Запись готового кода Си в выходной файл
            Files.write(Paths.get(outPath), sb.toString().getBytes(java.nio.charset.StandardCharsets.UTF_8));
            System.out.println("Патч успешно применен! Измененный код сохранен в: " + outPath);


        } catch (Exception e) {
            System.err.println("Произошла критическая ошибка при обработке:");
            e.printStackTrace();
            System.exit(1);
        }
    }

    private static int[] parseCoords(String attr) {
        Pattern pattern = Pattern.compile("\\[(\\d+),\\s*(\\d+)\\]");
        Matcher matcher = pattern.matcher(attr);
        if (matcher.find()) {
            return new int[]{Integer.parseInt(matcher.group(1)), Integer.parseInt(matcher.group(2))};
        }
        return new int[]{0, 0};
    }

    private static String extractLabel(String attr) {
        Pattern pattern = Pattern.compile(":\\s*(.*?)\\s*\\[");
        Matcher matcher = pattern.matcher(attr);
        return matcher.find() ? matcher.group(1) : "";
    }

    private static Tree findNode(Tree root, int start, int end) {
        if (root.getPos() == start && (root.getPos() + root.getLength()) == end) {
            return root;
        }
        for (Tree child : root.getChildren()) {
            Tree found = findNode(child, start, end);
            if (found != null) return found;
        }
        return null;
    }
}
