# 函数依赖与范式分析

- 依据：当前仓库的建表脚本（`database/02_create_tables.sql`；`database/er/StudentMS.sql` 字段一致，但外键定义较旧）。
- 说明：本文只依据当前表结构与约束推导，未改动数据库。

## 0. 分析前提与约定

1. **关系模式**取自 `database/02_create_tables.sql` 中 5 张表的实际列。
2. **函数依赖**只列在当前主键、唯一约束下确定成立的依赖；字段之间的业务推导关系（如 `ClassID → DeptID → Department.StudentCount`）属于跨关系依赖，不写成同一关系内的传递依赖。
3. **候选码**由主键和唯一约束共同确定：主键唯一非空，唯一索引在其所有列均非空时为候选码。唯一索引中存在可空列时，在关系理论意义下不构成候选码，需要修改约束（见第 5 节）。
4. **范式判定**：1NF → 2NF → 3NF → BCNF 逐级判断，所有非平凡函数依赖的决定因素都是候选码才达到 BCNF。

## 1. 总体结构

| 关系         | 中文名称        | 主键 / 候选码                     | 外码                       | 最高范式 |
| ------------ | --------------- | --------------------------------- | -------------------------- | -------- |
| Department   | 系信息表        | `DeptID`                          | 无                         | BCNF     |
| Class        | 班级信息表      | `ClassID`；`(DeptID, MajorName, EnrollmentYear)`（成立前提见 5.1） | `DeptID` → Department | BCNF（条件下） |
| Student      | 学生信息表      | `StudentID`                       | `ClassID` → Class          | BCNF     |
| Club         | 学会信息表      | `ClubID`                          | 无                         | BCNF     |
| Student_Club | 学生-学会关联表 | `(StudentID, ClubID)`             | `StudentID` → Student；`ClubID` → Club | BCNF |

## 2. 各关系详细分析

### 2.1 Department（系信息表）

**关系模式**

Department(DeptID, DeptName, OfficeLocation, StudentCount, DormArea)

**候选码与主码**

- 候选码：`DeptID`
- 主码：`DeptID`
- 外码：无

**函数依赖**

DeptID → {DeptName, OfficeLocation, StudentCount, DormArea}

**范式分析**

- 1NF：各字段均为原子属性。
- 2NF：非主属性完全依赖于 `DeptID`，无部分函数依赖。
- 3NF：不存在非主属性对候选码的传递函数依赖。
- BCNF：唯一非平凡函数依赖的决定因素是候选码 `DeptID`。

**最高范式：BCNF**

### 2.2 Class（班级信息表）

**关系模式**

Class(ClassID, MajorName, EnrollmentYear, DeptID, StudentCount)

**候选码与主码**

- 候选码：
  - `ClassID`（主键）
  - `(DeptID, MajorName, EnrollmentYear)`（由唯一索引 `uk_class_dept_major_year` 给出，**需 `EnrollmentYear NOT NULL` 才成立**，见 5.1）
- 主码：`ClassID`
- 外码：`DeptID`，参照 `Department(DeptID)`

**函数依赖**

- ClassID → {MajorName, EnrollmentYear, DeptID, StudentCount}
- (DeptID, MajorName, EnrollmentYear) → {ClassID, StudentCount}

**范式分析**

- 1NF：各字段均为原子属性。
- 2NF：非主属性对两个候选码都不存在部分函数依赖。
- 3NF：不存在非主属性对候选码的传递函数依赖。
- BCNF：两个非平凡函数依赖的决定因素都是候选码（第二个候选码以非空为前提）。

**最高范式：BCNF（条件：`EnrollmentYear` 非空且唯一约束生效）**

**与课件示例的区别**

课件中班级关系的候选码为：

ClassID, (MajorName, EnrollmentYear)

本系统将唯一性限定在同一系内（`UNIQUE (DeptID, MajorName, EnrollmentYear)`），因此候选码为：

ClassID, (DeptID, MajorName, EnrollmentYear)

即不同系允许存在专业相同、入学年份相同的班级。这是对课件规则的**放宽**，不是错误；但报告里必须写明该候选码的成立前提。

### 2.3 Student（学生信息表）

**关系模式**

Student(StudentID, StudentName, Age, ClassID, DormAreaOverride)

**候选码与主码**

- 候选码：`StudentID`
- 主码：`StudentID`
- 外码：`ClassID`，参照 `Class(ClassID)`（当前建表脚本带 `ON UPDATE CASCADE`）

**函数依赖**

StudentID → {StudentName, Age, ClassID, DormAreaOverride}

**范式分析**

- 1NF：各字段均为原子属性。
- 2NF：非主属性完全依赖于 `StudentID`。
- 3NF：不存在传递函数依赖。
- BCNF：唯一非平凡函数依赖的决定因素是候选码。

**最高范式：BCNF**

**说明：**

- `DormAreaOverride` 是学生个人的特殊宿舍区覆盖值；为空时实际宿舍区按 `Student.ClassID → Class.DeptID → Department.DormArea` 获取。宿舍区默认值存放在 Department，普通学生不在 Student 中重复存储。
- 该获取路径是**跨关系的查询路径**，不是 Student 关系内部的传递依赖，因此不构成违反 3NF/BCNF 的理由。
- `DormAreaOverride` 是管理员为个别学生设置的覆盖值，不能由 `Student` 的现有属性推出，保留为独立属性是合理的。
- `Age`、`DormAreaOverride` 可空；`ClassID` 非空，故每名学生必属于一个班级。

### 2.4 Club（学会信息表）

**关系模式**

Club(ClubID, ClubName, EstablishYear, Location)

**候选码与主码**

- 候选码：`ClubID`
- 主码：`ClubID`
- 外码：无

**函数依赖**

ClubID → {ClubName, EstablishYear, Location}

**范式分析**

- 1NF：各字段均为原子属性。
- 2NF：所有非主属性完全依赖于候选码。
- 3NF：不存在非主属性对候选码的传递函数依赖。
- BCNF：唯一非平凡函数依赖的决定因素为候选码。

**最高范式：BCNF**

**说明：** 当前 `Club` 表没有成员人数统计字段；学会人数来自视图 `v_ClubStudentCount`（`04_create_views.sql` 中的 `LEFT JOIN + COUNT`），因此 `Club` 自身既无该字段，也不存在相应的函数依赖。

### 2.5 Student_Club（学生—学会关联表）

**关系模式**

Student_Club(StudentID, ClubID, JoinYear)

**候选码与主码**

- 候选码：`(StudentID, ClubID)`
- 主码：`(StudentID, ClubID)`
- 外码：
  - `StudentID`，参照 `Student(StudentID)`
  - `ClubID`，参照 `Club(ClubID)`

**函数依赖**

(StudentID, ClubID) → JoinYear

**范式分析**

- 1NF：各字段均为原子属性。
- 2NF：`JoinYear` 完全依赖于整个复合主键，不存在部分函数依赖。
- 3NF：不存在非主属性对候选码的传递函数依赖。
- BCNF：唯一非平凡函数依赖的决定因素是复合候选码。

**最高范式：BCNF**

## 3. 汇总表

| 关系         | 候选码                                                        | 外码                              | 最高范式           |
| ------------ | ------------------------------------------------------------- | --------------------------------- | ------------------ |
| Department   | DeptID                                                        | 无                                | BCNF               |
| Class        | ClassID；(DeptID, MajorName, EnrollmentYear)（需非空）       | DeptID                            | BCNF（条件下）     |
| Student      | StudentID                                                     | ClassID                           | BCNF               |
| Club         | ClubID                                                        | 无                                | BCNF               |
| Student_Club | (StudentID, ClubID)                                           | StudentID、ClubID                 | BCNF               |

## 4. 可直接用于课程报告的总结

根据数据库规范化理论，对本系统设计的五个关系模式进行函数依赖分析：

1. **Department（系信息表）**：候选码为 `DeptID`，存在函数依赖 `DeptID → (DeptName, OfficeLocation, StudentCount, DormArea)`。所有非主属性完全依赖于候选码，且不存在非主属性之间的传递函数依赖，满足 BCNF。
2. **Class（班级信息表）**：候选码为 `ClassID` 和 `(DeptID, MajorName, EnrollmentYear)`，主码为 `ClassID`。主要函数依赖为 `ClassID → (MajorName, EnrollmentYear, DeptID, StudentCount)` 和 `(DeptID, MajorName, EnrollmentYear) → (ClassID, StudentCount)`。在 `EnrollmentYear` 非空且唯一约束有效的条件下，各函数依赖的决定因素均为候选码，满足 BCNF；与课件不同，本系统将班级唯一性限定在同系内。
3. **Student（学生信息表）**：候选码为 `StudentID`，存在函数依赖 `StudentID → (StudentName, Age, ClassID, DormAreaOverride)`。所有非主属性完全依赖于候选码，不存在传递函数依赖，满足 BCNF。
4. **Club（学会信息表）**：候选码为 `ClubID`，存在函数依赖 `ClubID → (ClubName, EstablishYear, Location)`。所有非主属性完全依赖于候选码，不存在传递函数依赖，满足 BCNF。
5. **Student_Club（学生—学会关联表）**：候选码为 `(StudentID, ClubID)`，存在函数依赖 `(StudentID, ClubID) → JoinYear`。非主属性 `JoinYear` 完全依赖于整个复合候选码，不存在部分函数依赖和传递函数依赖，满足 BCNF。

综上，在上述函数依赖及候选码设定成立的前提下，系统的五个关系模式均达到 BCNF（Boyce-Codd Normal Form）。此外，系内人数和班级人数属于派生统计数据，保留这些属性不会改变上述函数依赖下的范式判断，但需要通过触发器等机制维护其与学生实际记录的一致性。

## 5. 与当前设计的冲突、前提和建议修改

本节集中列出“范式结论成立的前提”与“当前实现/文档不一致”的地方。均**未修改**数据库和脚本，仅提出建议。

### 5.1 `Class` 的两个候选码有前提，需在报告里写明

- 第二条候选码 `(DeptID, MajorName, EnrollmentYear)` 依赖唯一索引 `uk_class_dept_major_year`，且只有 `EnrollmentYear` 为 `NOT NULL` 时才成立（当前建表脚本就是 `NOT NULL`）。若改为可空，MySQL 唯一索引允许出现多条带 NULL 的记录，候选码和 BCNF 结论都会失效。
- `UNIQUE (DeptID, MajorName, EnrollmentYear)` 限定在同系内，与课件“`(MajorName, EnrollmentYear)` 全局唯一”的示例不同：不同系允许同专业同年份的班级。这是本系统有意的设计放宽，报告里说明一句即可。
- 当前 `sp_ChangeClassID` 只改班号、不改专业/入学年份/所属系，因此需要确认业务口径就是“改号只换编号”，与上面的唯一性规则不冲突。

### 5.2 两份建表脚本的外键定义不一致（与范式无关）

- `database/02_create_tables.sql`：`Student.ClassID` 带 `ON UPDATE CASCADE`，外键有命名。
- `database/er/StudentMS.sql`：外键未写级联，名称由系统生成。
- `database/README.md` 已注明最终建表以 `02_create_tables.sql` 为准，本文分析也基于它。

### 5.3 其他文档里的过时表述（与范式无关）

- `docs/ER_Analysis.md` 新旧两版重复；第二版缺少 `DormArea`/`DormAreaOverride`，`EnrollmentYear` 备注写“默认值 NULL”，均与当前 SQL 冲突。
- 本文件未改动这些文档；如要合并，以 `database/02_create_tables.sql` 为唯一依据。

### 5.4 派生字段 `StudentCount`

- `Department.StudentCount`、`Class.StudentCount` 是学生计数，保留为统计字段不破坏 BCNF；一致性由 `05_create_triggers.sql` 的触发器维护，`sp_CheckDepartmentCount` 校核。
- 报告里写明它们是“为查询效率保留的派生统计字段”，直接 `UPDATE` 改数值或触发器安装前写入数据，都可能造成不一致。

### 5.5 证据范围

- 表结构：`database/02_create_tables.sql`、`database/er/StudentMS.sql`（对照）。
- 触发器、视图：`database/05_create_triggers.sql`、`database/04_create_views.sql`。
- 本次未连接实际 MySQL 实例，若库与脚本不一致，以 `SHOW CREATE TABLE` 结果为准并同步本文。
