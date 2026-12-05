-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Хост: 127.0.0.1
-- Время создания: Дек 05 2026 г., 08:26
-- Версия сервера: 10.4.28-MariaDB
-- Версия PHP: 8.2.4

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- База данных: `online_shool 34`
--

DELIMITER $$
--
-- Процедуры
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `AddCourse` (IN `p_name` VARCHAR(150), IN `p_months` INT, IN `p_price` DECIMAL(10,2), IN `p_cat_id` INT)   BEGIN
    INSERT INTO Courses (course_name, duration_months, price, category_id)
    VALUES (p_name, p_months, p_price, p_cat_id);
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `BackupCourses` ()   BEGIN
    DECLARE done INT DEFAULT 0;
    DECLARE v_id INT;
    DECLARE v_name VARCHAR(150);
    DECLARE v_price DECIMAL(10,2);

    DECLARE cur_courses CURSOR FOR
        SELECT course_id, course_name, price FROM Courses;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

    OPEN cur_courses;

    read_loop: LOOP
        FETCH cur_courses INTO v_id, v_name, v_price;
        IF done = 1 THEN
            LEAVE read_loop;
        END IF;

        INSERT INTO Courses_Backup (course_id, course_name, price, backup_date)
        VALUES (v_id, v_name, v_price, CURDATE());
    END LOOP;

    CLOSE cur_courses;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `CalcStats` ()   BEGIN
    DECLARE v_avg DECIMAL(10,2);
    DECLARE v_sum DECIMAL(10,2);
    DECLARE v_max DECIMAL(10,2);
    DECLARE v_min DECIMAL(10,2);

    SELECT AVG(price), SUM(price), MAX(price), MIN(price)
    INTO v_avg, v_sum, v_max, v_min
    FROM Courses;

    INSERT INTO Course_Stats (report_date, avg_price, sum_price, max_price, min_price)
    VALUES (CURDATE(), v_avg, v_sum, v_max, v_min);
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `ChangePrice` (IN `p_course_id` INT, IN `p_new_price` DECIMAL(10,2))   BEGIN
    UPDATE Courses
    SET price = p_new_price
    WHERE course_id = p_course_id;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `IncreaseAllPrices` (IN `p_bonus` DECIMAL(10,2))   BEGIN
    DECLARE done INT DEFAULT 0;
    DECLARE v_id INT;
    DECLARE v_price DECIMAL(10,2);

    DECLARE cur_prices CURSOR FOR
        SELECT course_id, price FROM Courses;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

    OPEN cur_prices;

    price_loop: LOOP
        FETCH cur_prices INTO v_id, v_price;
        IF done = 1 THEN
            LEAVE price_loop;
        END IF;

        UPDATE Courses
        SET price = v_price + p_bonus
        WHERE course_id = v_id;
    END LOOP;

    CLOSE cur_prices;
END$$

--
-- Функции
--
CREATE DEFINER=`root`@`localhost` FUNCTION `CountEnrollmentsByStatus` (`p_status` VARCHAR(50)) RETURNS INT(11) DETERMINISTIC BEGIN
    DECLARE v_total INT;

    SELECT COUNT(*) INTO v_total
    FROM Enrollments
    WHERE status = p_status;

    RETURN v_total;
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `CountExpensiveCourses` (`p_min_price` DECIMAL(10,2)) RETURNS INT(11) DETERMINISTIC BEGIN
    DECLARE v_count INT;

    SELECT COUNT(*) INTO v_count
    FROM Courses
    WHERE price > p_min_price;

    RETURN v_count;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Дублирующая структура для представления `active_enrollments`
-- (См. Ниже фактическое представление)
--
CREATE TABLE `active_enrollments` (
`full_name` varchar(150)
,`course_name` varchar(150)
,`payment_date` date
,`status` varchar(50)
);

-- --------------------------------------------------------

--
-- Структура таблицы `categories`
--

CREATE TABLE `categories` (
  `category_id` int(11) NOT NULL,
  `category_name` varchar(100) NOT NULL,
  `courses_count` int(11) DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `categories`
--

INSERT INTO `categories` (`category_id`, `category_name`, `courses_count`) VALUES
(1, 'Программирование', 2),
(2, 'Дизайн', 1);

-- --------------------------------------------------------

--
-- Структура таблицы `courses`
--

CREATE TABLE `courses` (
  `course_id` int(11) NOT NULL,
  `course_name` varchar(150) NOT NULL,
  `duration_months` int(11) DEFAULT NULL,
  `price` decimal(10,2) DEFAULT NULL,
  `category_id` int(11) DEFAULT NULL,
  `teacher_id` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `courses`
--

INSERT INTO `courses` (`course_id`, `course_name`, `duration_months`, `price`, `category_id`, `teacher_id`) VALUES
(1, 'Базы данных и SQL', 3, 28000.00, 1, 1),
(2, 'Веб-дизайн в Figma', 2, 19000.00, 2, 1),
(3, 'Python-разработчик', 4, 33000.00, 1, NULL);

--
-- Триггеры `courses`
--
DELIMITER $$
CREATE TRIGGER `after_course_delete` AFTER DELETE ON `courses` FOR EACH ROW BEGIN
    UPDATE Categories
    SET courses_count = courses_count - 1
    WHERE category_id = OLD.category_id;
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `after_course_insert` AFTER INSERT ON `courses` FOR EACH ROW BEGIN
    UPDATE Categories
    SET courses_count = courses_count + 1
    WHERE category_id = NEW.category_id;
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `before_course_price_update` BEFORE UPDATE ON `courses` FOR EACH ROW BEGIN
    IF NEW.price < 0 THEN
        SET NEW.price = 0;
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `courses_backup`
--

CREATE TABLE `courses_backup` (
  `backup_id` int(11) NOT NULL,
  `course_id` int(11) DEFAULT NULL,
  `course_name` varchar(150) DEFAULT NULL,
  `price` decimal(10,2) DEFAULT NULL,
  `backup_date` date DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `courses_backup`
--

INSERT INTO `courses_backup` (`backup_id`, `course_id`, `course_name`, `price`, `backup_date`) VALUES
(1, 1, 'Базы данных и SQL', 27000.00, '2026-12-05'),
(2, 2, 'Веб-дизайн в Figma', 18000.00, '2026-12-05'),
(3, 3, 'Python-разработчик', 32000.00, '2026-12-05');

-- --------------------------------------------------------

--
-- Структура таблицы `course_stats`
--

CREATE TABLE `course_stats` (
  `stat_id` int(11) NOT NULL,
  `report_date` date DEFAULT NULL,
  `avg_price` decimal(10,2) DEFAULT NULL,
  `sum_price` decimal(10,2) DEFAULT NULL,
  `max_price` decimal(10,2) DEFAULT NULL,
  `min_price` decimal(10,2) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `course_stats`
--

INSERT INTO `course_stats` (`stat_id`, `report_date`, `avg_price`, `sum_price`, `max_price`, `min_price`) VALUES
(1, '2026-12-05', 21500.00, 43000.00, 25000.00, 18000.00),
(2, '2026-12-05', 25666.67, 77000.00, 32000.00, 18000.00);

-- --------------------------------------------------------

--
-- Структура таблицы `enrollments`
--

CREATE TABLE `enrollments` (
  `student_id` int(11) NOT NULL,
  `course_id` int(11) NOT NULL,
  `payment_date` date NOT NULL,
  `status` varchar(50) DEFAULT 'Новый'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `enrollments`
--

INSERT INTO `enrollments` (`student_id`, `course_id`, `payment_date`, `status`) VALUES
(1, 1, '2026-10-01', 'Оплачено'),
(1, 2, '2026-11-13', 'Оплачено'),
(2, 2, '2026-10-05', 'Оплачено');

-- --------------------------------------------------------

--
-- Структура таблицы `lessons`
--

CREATE TABLE `lessons` (
  `lesson_id` int(11) NOT NULL,
  `course_id` int(11) NOT NULL,
  `lesson_order` int(11) NOT NULL,
  `title` varchar(200) NOT NULL,
  `video_url` varchar(255) DEFAULT NULL,
  `is_live_webinar` tinyint(1) DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `lessons`
--

INSERT INTO `lessons` (`lesson_id`, `course_id`, `lesson_order`, `title`, `video_url`, `is_live_webinar`) VALUES
(1, 1, 1, 'Введение в реляционные БД', NULL, 0),
(2, 1, 2, 'Основы оператора SELECT', NULL, 0),
(3, 2, 1, 'Знакомство с интерфейсом Figma', NULL, 1);

-- --------------------------------------------------------

--
-- Структура таблицы `progress`
--

CREATE TABLE `progress` (
  `student_id` int(11) NOT NULL,
  `course_id` int(11) NOT NULL,
  `lesson_id` int(11) NOT NULL,
  `grade` varchar(20) DEFAULT 'Не сдано',
  `commentary` text DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `progress`
--

INSERT INTO `progress` (`student_id`, `course_id`, `lesson_id`, `grade`, `commentary`) VALUES
(1, 1, 1, 'Отлично', 'Задание выполнено полностью без ошибок!');

-- --------------------------------------------------------

--
-- Структура таблицы `reviews`
--

CREATE TABLE `reviews` (
  `student_name` varchar(16) DEFAULT NULL,
  `course_name` varchar(18) DEFAULT NULL,
  `rating` varchar(2) DEFAULT NULL,
  `review_text` varchar(38) DEFAULT NULL,
  `review_date` varchar(10) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Дамп данных таблицы `reviews`
--

INSERT INTO `reviews` (`student_name`, `course_name`, `rating`, `review_text`, `review_date`) VALUES
('Алексей Петров', 'Базы данных и SQL', '5', 'Отличный курс, всё понятно', '2026-10-10'),
('Мария Сидорова', 'Веб-дизайн в Figma', '5', 'Очень понравились практические задания', '2026-10-12'),
('Иван Смирнов', 'Python-разработчик', '4', 'Хорошо, но местами сложно', '2026-10-14'),
('Елена Козлова', 'Базы данных и SQL', '5', '', '2026-10-15'),
('Дмитрий Волков', 'Веб-дизайн в Figma', '4', 'Полезный материал для новичков', '2026-10-16'),
('Дмитрий Волков', 'Веб-дизайн в Figma', '4', 'Полезный материал для новичков', '2026-10-16'),
('Ольга Морозова', 'Python-разработчик', '99', 'Супер курс, ставлю сто баллов!', '2026-10-18'),
('Сергей Новиков', 'Базы данных и SQL', '3', 'Хотелось бы больше примеров', '2026-10-19'),
('Анна Павлова', 'Веб-дизайн в Figma', '5', 'Лучшее обучение из всех', '2026-10-20'),
('Максим Соколов', 'Python-разработчик', '5', 'Всё четко и по делу', '2026-10-21'),
('Наталья Лебедева', 'Базы данных и SQL', '', 'Нормально', '2026-10-22'),
('Артем Ковалев', 'Веб-дизайн в Figma', '4', 'Удобная платформа', '2026-10-23'),
('Виктория Зайцева', 'Python-разработчик', '5', 'Спасибо преподавателям!', '2026-10-24'),
('Кирилл Егоров', 'Базы данных и SQL', '2', 'Слишком быстрый темп', '2026-10-25'),
('Полина Орлова', 'Веб-дизайн в Figma', '-5', 'Не открылось видео на 2 уроке', '2026-10-26'),
('Роман Макаров', 'Python-разработчик', '5', 'Рекомендую друзьям', '2026-10-27'),
('Татьяна Андреева', 'Базы данных и SQL', '4', 'Хорошая подача теории', '2026-10-28'),
('Денис Захаров', 'Веб-дизайн в Figma', '5', '', '2026-10-29'),
('Юлия Борисова', 'Python-разработчик', '4', 'Интересные домашние работы', '2026-10-30'),
('Юлия Борисова', 'Python-разработчик', '4', 'Интересные домашние работы', '2026-10-30'),
('Глеб Тихонов', 'Базы данных и SQL', '5', 'Разобрался в SQL с нуля', '2026-11-01'),
('Светлана Крылова', 'Веб-дизайн в Figma', '5', 'Отличная обратная связь', '2026-11-02');

-- --------------------------------------------------------

--
-- Дублирующая структура для представления `reviews_analytics`
-- (См. Ниже фактическое представление)
--
CREATE TABLE `reviews_analytics` (
`student_name` varchar(16)
,`course_name` varchar(18)
,`review_date` varchar(10)
,`ocenka` int(2)
,`mesto` bigint(21)
,`gruppa` bigint(21)
,`predydushaya_ocenka` bigint(2)
,`skolzyashee_srednee` decimal(5,2)
);

-- --------------------------------------------------------

--
-- Структура таблицы `students`
--

CREATE TABLE `students` (
  `student_id` int(11) NOT NULL,
  `full_name` varchar(150) NOT NULL,
  `email` varchar(100) NOT NULL,
  `phone` varchar(20) NOT NULL,
  `birth_date` date DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `students`
--

INSERT INTO `students` (`student_id`, `full_name`, `email`, `phone`, `birth_date`) VALUES
(1, 'Алексей Петров', 'alex@mail.ru', '+79991112233', '2001-05-15'),
(2, 'Мария Сидорова', 'maria@yandex.ru', '+79994445566', '2002-11-23');

-- --------------------------------------------------------

--
-- Структура таблицы `teachers`
--

CREATE TABLE `teachers` (
  `teacher_id` int(11) NOT NULL,
  `full_name` varchar(150) NOT NULL,
  `email` varchar(100) NOT NULL,
  `specialization` varchar(100) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `teachers`
--

INSERT INTO `teachers` (`teacher_id`, `full_name`, `email`, `specialization`) VALUES
(1, 'Иван Иванов', 'ivan@school.ru', 'Python & SQL');

-- --------------------------------------------------------

--
-- Структура для представления `active_enrollments`
--
DROP TABLE IF EXISTS `active_enrollments`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `active_enrollments`  AS SELECT `students`.`full_name` AS `full_name`, `courses`.`course_name` AS `course_name`, `enrollments`.`payment_date` AS `payment_date`, `enrollments`.`status` AS `status` FROM ((`enrollments` join `students` on(`enrollments`.`student_id` = `students`.`student_id`)) join `courses` on(`enrollments`.`course_id` = `courses`.`course_id`)) ;

-- --------------------------------------------------------

--
-- Структура для представления `reviews_analytics`
--
DROP TABLE IF EXISTS `reviews_analytics`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `reviews_analytics`  AS SELECT `reviews`.`student_name` AS `student_name`, `reviews`.`course_name` AS `course_name`, `reviews`.`review_date` AS `review_date`, cast(`reviews`.`rating` as signed) AS `ocenka`, dense_rank() over ( order by cast(`reviews`.`rating` as signed) desc) AS `mesto`, ntile(4) over ( order by str_to_date(`reviews`.`review_date`,'%Y-%m-%d')) AS `gruppa`, lag(cast(`reviews`.`rating` as signed),1) over ( order by str_to_date(`reviews`.`review_date`,'%Y-%m-%d')) AS `predydushaya_ocenka`, round(avg(cast(`reviews`.`rating` as signed)) over ( order by str_to_date(`reviews`.`review_date`,'%Y-%m-%d') rows between 2 preceding and  current row ),2) AS `skolzyashee_srednee` FROM `reviews` WHERE cast(nullif(`reviews`.`rating`,'') as signed) between 1 and 5 ;

--
-- Индексы сохранённых таблиц
--

--
-- Индексы таблицы `categories`
--
ALTER TABLE `categories`
  ADD PRIMARY KEY (`category_id`);

--
-- Индексы таблицы `courses`
--
ALTER TABLE `courses`
  ADD PRIMARY KEY (`course_id`),
  ADD KEY `fk_course_category` (`category_id`),
  ADD KEY `fk_course_teacher` (`teacher_id`),
  ADD KEY `idx_course_name` (`course_name`);

--
-- Индексы таблицы `courses_backup`
--
ALTER TABLE `courses_backup`
  ADD PRIMARY KEY (`backup_id`);

--
-- Индексы таблицы `course_stats`
--
ALTER TABLE `course_stats`
  ADD PRIMARY KEY (`stat_id`);

--
-- Индексы таблицы `enrollments`
--
ALTER TABLE `enrollments`
  ADD PRIMARY KEY (`student_id`,`course_id`),
  ADD KEY `fk_enroll_course` (`course_id`);

--
-- Индексы таблицы `lessons`
--
ALTER TABLE `lessons`
  ADD PRIMARY KEY (`lesson_id`),
  ADD KEY `fk_lesson_course` (`course_id`);

--
-- Индексы таблицы `progress`
--
ALTER TABLE `progress`
  ADD PRIMARY KEY (`student_id`,`course_id`,`lesson_id`),
  ADD KEY `fk_progress_lesson` (`lesson_id`);

--
-- Индексы таблицы `students`
--
ALTER TABLE `students`
  ADD PRIMARY KEY (`student_id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- Индексы таблицы `teachers`
--
ALTER TABLE `teachers`
  ADD PRIMARY KEY (`teacher_id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- AUTO_INCREMENT для сохранённых таблиц
--

--
-- AUTO_INCREMENT для таблицы `categories`
--
ALTER TABLE `categories`
  MODIFY `category_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT для таблицы `courses`
--
ALTER TABLE `courses`
  MODIFY `course_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT для таблицы `courses_backup`
--
ALTER TABLE `courses_backup`
  MODIFY `backup_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT для таблицы `course_stats`
--
ALTER TABLE `course_stats`
  MODIFY `stat_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT для таблицы `lessons`
--
ALTER TABLE `lessons`
  MODIFY `lesson_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT для таблицы `students`
--
ALTER TABLE `students`
  MODIFY `student_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT для таблицы `teachers`
--
ALTER TABLE `teachers`
  MODIFY `teacher_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- Ограничения внешнего ключа сохраненных таблиц
--

--
-- Ограничения внешнего ключа таблицы `courses`
--
ALTER TABLE `courses`
  ADD CONSTRAINT `fk_course_category` FOREIGN KEY (`category_id`) REFERENCES `categories` (`category_id`),
  ADD CONSTRAINT `fk_course_teacher` FOREIGN KEY (`teacher_id`) REFERENCES `teachers` (`teacher_id`);

--
-- Ограничения внешнего ключа таблицы `enrollments`
--
ALTER TABLE `enrollments`
  ADD CONSTRAINT `fk_enroll_course` FOREIGN KEY (`course_id`) REFERENCES `courses` (`course_id`),
  ADD CONSTRAINT `fk_enroll_student` FOREIGN KEY (`student_id`) REFERENCES `students` (`student_id`);

--
-- Ограничения внешнего ключа таблицы `lessons`
--
ALTER TABLE `lessons`
  ADD CONSTRAINT `fk_lesson_course` FOREIGN KEY (`course_id`) REFERENCES `courses` (`course_id`);

--
-- Ограничения внешнего ключа таблицы `progress`
--
ALTER TABLE `progress`
  ADD CONSTRAINT `fk_progress_enroll` FOREIGN KEY (`student_id`,`course_id`) REFERENCES `enrollments` (`student_id`, `course_id`),
  ADD CONSTRAINT `fk_progress_lesson` FOREIGN KEY (`lesson_id`) REFERENCES `lessons` (`lesson_id`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
