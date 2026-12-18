import pandas as pd
import mysql.connector
import os

# ------------------------------------------------------------
# Goldman Sachs Capstone - load the 4 main CSVs into MySQL
# ------------------------------------------------------------

# CHANGE 1: your four CSV files and the table name for each
csv_files = [
    ('loan.csv', 'loan'),
    ('customer.csv', 'customer'),
    ('state_region.csv', 'state_region'),
    ('loan_purposes.csv', 'loan_purposes')
]

# CHANGE 2: your MySQL login (only the password should need editing)
conn = mysql.connector.connect(
    host='localhost',
    user='root',
    password='!@#Suresh1233',      # <-- put your MySQL password here
    database='goldman_sachs'
)
cursor = conn.cursor()

# CHANGE 3: the folder where the CSV files are (keep the r before the quote)
folder_path = r'C:\Users\YourName\goldman-sachs-capstone\data'   # <-- your folder


def get_sql_type(dtype):
    if pd.api.types.is_integer_dtype(dtype):
        return 'INT'
    elif pd.api.types.is_float_dtype(dtype):
        return 'DOUBLE'            # DOUBLE is more precise than FLOAT for money and rates
    elif pd.api.types.is_bool_dtype(dtype):
        return 'BOOLEAN'
    elif pd.api.types.is_datetime64_any_dtype(dtype):
        return 'DATETIME'
    else:
        return 'TEXT'


for csv_file, table_name in csv_files:
    file_path = os.path.join(folder_path, csv_file)

    # Read the CSV file into a pandas DataFrame
    df = pd.read_csv(file_path, low_memory=False)

    print(f"Processing {csv_file}: {len(df):,} rows")
    print(f"Missing values per column:\n{df.isnull().sum()}\n")

    # Clean column names
    df.columns = [col.replace(' ', '_').replace('-', '_').replace('.', '_') for col in df.columns]

    # CHANGE 4: drop the table first, so running the script again never duplicates rows
    cursor.execute(f'DROP TABLE IF EXISTS `{table_name}`')

    # Create the table with data types guessed from pandas
    columns = ', '.join([f'`{col}` {get_sql_type(df[col].dtype)}' for col in df.columns])
    cursor.execute(f'CREATE TABLE `{table_name}` ({columns})')

    # CHANGE 5: insert in batches of 5,000 rows instead of one row at a time (much faster)
    cols = ', '.join(f'`{c}`' for c in df.columns)
    placeholders = ', '.join(['%s'] * len(df.columns))
    sql = f"INSERT INTO `{table_name}` ({cols}) VALUES ({placeholders})"

    # Convert each value to a plain Python type; empty values become NULL
    rows = [
        tuple(None if pd.isna(x) else (x.item() if hasattr(x, 'item') else x) for x in r)
        for r in df.itertuples(index=False)
    ]

    for i in range(0, len(rows), 5000):
        cursor.executemany(sql, rows[i:i + 5000])

    conn.commit()
    print(f"Loaded {len(rows):,} rows into {table_name}\n")

# Close the connection
conn.close()
print("All tables loaded.")
