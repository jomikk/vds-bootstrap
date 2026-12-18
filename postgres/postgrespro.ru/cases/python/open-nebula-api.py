import xmlrpc.client
import xml.dom.minidom

# Предположим, response — это сырой XML-ответ
# Извлекаем строку и форматируем
proxy = xmlrpc.client.ServerProxy("http://one.d.postgrespro.ru:2633/RPC2")
result = proxy.one.vmpool.info("user:pass", -2, -1, -1, -1)
# result[1] — это уже декодированная XML-строка
print(xml.dom.minidom.parseString(result[1]).toprettyxml())
