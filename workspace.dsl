workspace "ІС репетитора та учня" "Модель C4 інформаційної системи управління навчальним процесом репетитора та учня (ЛР № 8)" {

    !impliedRelationships false

    model {
        // Особи - основні актори ЛР № 6
        student = person "Учень" "Переглядає розклад, теми, ДЗ і фідбек, отримує нагадування (ST-02)"
        owner = person "Власник платформи" "Переглядає бізнес-метрики, керує тарифними планами й правами модераторів (ST-04)"
        moderator = person "Модератор" "Переглядає базові метрики використання, блокує облікові записи (ST-05)"
        tutor = person "Репетитор" "Планує заняття, фіксує їх результати, формує інвойси, налаштовує нагадування (ST-01)"
        guardian = person "Батько / опікун" "Переглядає навчальну інформацію та інвойси дитини без права редагування, оплачує інвойси (ST-03, CON-02)"

        // Зовнішні системи - другорядні актори ЛР № 6
        pay = softwareSystem "Платіжний сервіс" "Зовнішній сервіс онлайн-оплати (LiqPay, Stripe або WayForPay, TBD-01): приймає оплату інвойсу й повідомляє про її результат (ST-06)" "External"
        notify = softwareSystem "Сервіс email/push-розсилки" "Зовнішній сервіс доставки повідомлень учням (DEP-02)" "External"

        tis = softwareSystem "ІС репетитора та учня" "Розклад занять без конфліктів, облік результатів і ДЗ, автоматичні інвойси, нагадування, батьківський доступ, метрики платформи" {

            spa = container "Вебзастосунок" "Інтерфейс усіх ролей: розклад, результати занять, інвойси, перегляд для учня й батьків, адміністрування" "TypeScript, React 19 (SPA)" "Browser"

            api = container "API-сервер" "Логіка прецедентів UC-01–UC-15, автентифікація й авторизація за ролями, приймання повідомлень платіжного сервісу" "TypeScript, NestJS 12, Node.js 24 LTS" {
                group "Шар представлення" {
                    secFilter = component "Фільтр безпеки" "Перевіряє токен доступу й роль; без потрібної ролі повертає HTTP 403 (QR-04, CON-02, CON-03)" "NestJS Guard, JWT"
                    adminCtl = component "Контролер адміністрування" "REST-ресурси метрик, блокування облікових записів, тарифних планів і прав модераторів (UC-11–UC-15)" "NestJS Controller"
                    studyCtl = component "Контролер навчання й розкладу" "REST-ресурси профілів учнів, прив’язки батьків, занять і правил нагадувань (UC-01–UC-04, UC-07)" "NestJS Controller"
                    lessonCtl = component "Контролер занять" "REST-ресурси результатів занять, ДЗ і навчальної історії (UC-05, UC-09, UC-10)" "NestJS Controller"
                    invoiceCtl = component "Контролер інвойсів" "REST-ресурси формування інвойсу й перегляду його статусу (UC-06, UC-10)" "NestJS Controller"
                }
                group "Шар застосунку й домену" {
                    adminSvc = component "Сервіс адміністрування й метрик" "Агрегує метрики, блокує облікові записи, керує тарифами й правами модераторів (UC-11–UC-15)" "NestJS-сервіс"
                    scheduleSvc = component "Сервіс навчання й розкладу" "Профілі й прив’язки, разові та регулярні заняття, перевірка конфліктів і альтернативний слот, правила нагадувань (UC-01–UC-04, UC-07)" "NestJS-сервіс"
                    lessonMgr = component "Керування заняттями" "Фіксує результат заняття й ДЗ, формує навчальну історію за роллю (UC-05, UC-09, UC-10)" "NestJS-сервіс"
                    invoiceMgr = component "Керування інвойсами" "Формує інвойс за оплачуваними заняттями, ініціює оплату, обробляє її результат, позначає прострочені інвойси (UC-06)" "NestJS-сервіс"
                }
                group "Шар інфраструктури" {
                    repos = component "Репозиторії MySQL" "Реалізують ІРепозиторійЗанять, ІРепозиторійНавчань, ІРепозиторійІнвойсів та репозиторії інших агрегатів (патерн Repository)" "mysql2"
                    payAdapter = component "Адаптер платіжного сервісу" "Реалізує ІПлатіжнийШлюз: створює платіж, приймає webhook, перевіряє підпис, перетворює статус на ТипПлатіжноїПодії (патерн Adapter, QR-05)" "NestJS Controller, fetch (Node.js)"
                }
            }

            worker = container "Фоновий обробник" "Виконує дії за часом: формує нагадування за правилами й передає їх на доставку (UC-08), позначає прострочені інвойси (потік 7b UC-06)" "TypeScript, NestJS 12 (@nestjs/schedule), Node.js 24 LTS"

            db = container "База даних tutoring_db" "12 таблиць ЛР № 4: Користувач, Репетитор, Навчання, Опіка, Заняття, Результат_заняття, Домашнє_завдання, Інвойс, Платіжна_подія, Тарифний_план, Правило_нагадування, Канал_сповіщення" "MySQL 8.0.46" "Database"
        }

        // Рівень 1 - системний контекст (без технологій)
        tutor -> tis "Планує заняття, фіксує результати, формує інвойси"
        student -> tis "Переглядає розклад, теми, ДЗ і фідбек"
        guardian -> tis "Переглядає навчальну інформацію та інвойси дитини"
        moderator -> tis "Переглядає метрики використання, блокує облікові записи"
        owner -> tis "Переглядає бізнес-метрики, керує тарифами й модераторами"
        guardian -> pay "Оплачує інвойс на сторінці сервісу"
        tis -> pay "Створює платежі за інвойсами"
        pay -> tis "Повідомляє про результат оплати" "" "Async"
        tis -> notify "Передає нагадування на доставку"
        notify -> student "Доставляє нагадування про заняття й дедлайни ДЗ"

        // Рівень 2 - контейнери
        tutor -> spa "Працює з розкладом, заняттями та інвойсами" "HTTPS"
        student -> spa "Переглядає розклад та історію занять" "HTTPS"
        guardian -> spa "Переглядає навчальну інформацію та інвойси дитини" "HTTPS"
        moderator -> spa "Переглядає метрики, модерує облікові записи" "HTTPS"
        owner -> spa "Переглядає бізнес-метрики, керує тарифами" "HTTPS"
        spa -> api "Викликає REST API з токеном доступу" "JSON/HTTPS"
        api -> db "Читає й записує дані" "SQL/TCP (mysql2)"
        api -> pay "Створює платіж за інвойсом" "JSON/HTTPS"
        pay -> api "Надсилає повідомлення про результат оплати" "HTTPS (webhook)" "Async"
        worker -> db "Читає правила й заняття, позначає прострочені інвойси" "SQL/TCP (mysql2)"
        worker -> notify "Передає нагадування на доставку" "JSON/HTTPS"

        // Рівень 3 - компоненти контейнера «API-сервер»
        spa -> secFilter "Надсилає запити з токеном доступу" "JSON/HTTPS"
        secFilter -> studyCtl "Передає запит репетитора"
        secFilter -> lessonCtl "Передає запит із перевіреною роллю"
        secFilter -> invoiceCtl "Передає запит із перевіреною роллю"
        secFilter -> adminCtl "Передає запит модератора або власника"
        studyCtl -> scheduleSvc "Створює заняття, перевіряє конфлікти"
        lessonCtl -> lessonMgr "Фіксує результат, запитує історію"
        invoiceCtl -> invoiceMgr "Формує інвойс, запитує статус"
        adminCtl -> adminSvc "Запитує метрики, змінює облікові записи й тарифи"
        scheduleSvc -> repos "Читає й зберігає навчання, заняття, правила"
        lessonMgr -> repos "Читає й зберігає агрегат «Заняття»"
        invoiceMgr -> repos "Читає оплачувані заняття, зберігає агрегат «Інвойс»"
        adminSvc -> repos "Читає дані для метрик, змінює облікові записи"
        invoiceMgr -> payAdapter "Ініціює оплату через ІПлатіжнийШлюз"
        payAdapter -> invoiceMgr "Передає результат оплати"
        payAdapter -> pay "Створює платіж" "JSON/HTTPS"
        pay -> payAdapter "Надсилає повідомлення про результат оплати" "HTTPS (webhook)" "Async"
        repos -> db "Читає й записує дані" "SQL/TCP (mysql2)"

        // Розгортання
        prod = deploymentEnvironment "Production" {
            deploymentNode "Пристрій користувача" "" "ПК, ноутбук або смартфон" {
                deploymentNode "Веб-браузер" "" "Актуальна версія Chrome, Edge, Firefox або Safari" {
                    spaInst = containerInstance spa
                }
            }
            deploymentNode "Хмарний сервер (VPS)" "" "Ubuntu Server 24.04 LTS" {
                deploymentNode "Docker Engine" "" "Docker Engine, Docker Compose" {
                    proxy = infrastructureNode "Зворотний проксі" "Завершує TLS, роздає файли вебзастосунку, розподіляє запити /api між екземплярами API, приймає webhook" "nginx"
                    deploymentNode "Контейнер API" "" "Docker-образ node:24" "" 2 {
                        apiInst = containerInstance api
                    }
                    deploymentNode "Контейнер обробника" "" "Docker-образ node:24" {
                        workerInst = containerInstance worker
                    }
                    deploymentNode "Контейнер СКБД" "" "Docker-образ mysql:8.0.46, том для даних, щоденна резервна копія" {
                        dbInst = containerInstance db
                    }
                }
            }

            spaInst -> proxy "Завантажує вебзастосунок і надсилає запити до API" "HTTPS, порт 443"
            proxy -> apiInst "Передає запити до API" "HTTP, порт 8080"
        }
    }

    views {
        systemContext tis "Context" "Діаграма системного контексту ІС репетитора та учня" {
            include *
            autoLayout tb
        }

        container tis "Containers" "Діаграма контейнерів ІС репетитора та учня" {
            include *
            // зв’язки між зовнішніми елементами показано на діаграмі контексту
            exclude relationship==guardian->pay
            exclude relationship==notify->student
            autoLayout tb
        }

        component api "ComponentsApi" "Діаграма компонентів контейнера «API-сервер»" {
            include *
            autoLayout tb
        }

        dynamic tis "UC06" "Динамічна діаграма UC-06 «Сформувати інвойс за період»" {
            // порядок і зміст - за діаграмою послідовностей UC-06 ЛР № 7 (повідомлення 1.0-1.35)
            tutor -> spa "Обирає навчання й розрахунковий період"
            spa -> api "Надсилає запит на формування інвойсу"
            api -> db "Читає навчання й оплачувані заняття за період"
            api -> db "Зберігає інвойс із розрахованою сумою"
            api -> pay "Створює платіж на суму інвойсу"
            api -> db "Прив’язує до інвойсу ідентифікатор платіжного запиту"
            pay -> api "Повідомляє про результат оплати (webhook)"
            api -> db "Зберігає платіжну подію й новий статус інвойсу"
            tutor -> spa "Переглядає статус інвойсу"
            spa -> api "Запитує інвойс із поточним статусом"
            api -> db "Читає інвойс"
            autoLayout lr
        }

        deployment tis "Production" "Deployment" "Діаграма розгортання ІС репетитора та учня, середовище Production" {
            include *
            // запити з браузера проходять через зворотний проксі
            exclude relationship==spaInst->apiInst
            autoLayout lr 400 600
        }

        terminology {
            person "Особа"
            softwareSystem "Програмна система"
            container "Контейнер"
            component "Компонент"
            deploymentNode "Вузол розгортання"
            infrastructureNode "Інфраструктурний вузол"
            relationship "Зв'язок"
        }

        styles {
            element "Element" {
                color #ffffff
            }
            element "Person" {
                shape Person
                background #08427b
            }
            element "Software System" {
                background #1168bd
            }
            element "External" {
                background #8b8b8b
            }
            element "Container" {
                background #438dd5
            }
            element "Browser" {
                shape WebBrowser
            }
            element "Database" {
                shape Cylinder
            }
            element "Component" {
                background #b7d6f4
                color #000000
            }
            element "Deployment Node" {
                background #ffffff
                color #000000
                stroke #888888
            }
            element "Infrastructure Node" {
                background #e5e5e5
                color #000000
            }
            relationship "Relationship" {
                style dashed
            }
            relationship "Async" {
                style dotted
            }
        }
    }

}
