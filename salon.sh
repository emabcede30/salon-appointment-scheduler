#!/bin/bash

# Connect to 'postgres' initially to drop/create the 'salon' database
PSQL="psql --username=freecodecamp --dbname=postgres -c"

# Connect directly to the salon database
PSQL="psql --username=freecodecamp --dbname=salon --tuples-only --no-align -c"

echo -e "\n~~~ Checking Salon Database Structure ~~~\n"

# 1. Create tables ONLY if they don't exist
# This preserves your data!
$PSQL "
  CREATE TABLE IF NOT EXISTS customers(
    customer_id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    phone VARCHAR(20) UNIQUE NOT NULLpp
  );

  CREATE TABLE IF NOT EXISTS services(
    service_id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL
  );

  CREATE TABLE IF NOT EXISTS appointments(
    appointment_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES customers(customer_id),
    service_id INT REFERENCES services(service_id),
    time VARCHAR(50) NOT NULL
  );
"

# 2. Add services only if the table is empty
# This prevents duplicate 'cut', 'color', etc.
SERVICE_COUNT=$($PSQL "SELECT COUNT(*) FROM services")
if [[ $SERVICE_COUNT -eq 0 ]]
then
  echo "Seeding initial services..."
  $PSQL "INSERT INTO services(name) VALUES('cut'), ('color'), ('perm'), ('style'), ('trim');"
fi

echo "Database is ready. Existing data preserved."

# # Display Table Structure (List of tables)
# echo "List of tables in 'salon' database:"
# echo "$($PSQL "\dt")"

# echo -e "\n~~~ SERVICES LIST ~~~"
# # Display specific table data
# SERVICES=$($PSQL "SELECT * FROM services")
# echo "$SERVICES"

# echo -e "\n~~~ CUSTOMER CONTACTS ~~~"
# CUSTOMERS=$($PSQL "SELECT name, phone FROM customers")
# echo "$CUSTOMERS"

echo -e "\n~~~~~ MY SALON ~~~~~"

# Define the function
SERVICES_MENU() {
  # If an argument is passed (like an error message), display it
  if [[ $1 ]]
  then
    echo -e "\n$1"
  fi

  echo -e "\nWelcome to My Salon, how can I help you?"
  
  # Get and display services
  AVAILABLE_SERVICES=$($PSQL "SELECT service_id, name FROM services ORDER BY service_id")
  
  echo "$AVAILABLE_SERVICES" | while IFS="|" read SERVICE_ID NAME
  do
    echo "$SERVICE_ID) $NAME"
  done

  # Get user input
  read SERVICE_ID_SELECTED

  # Check if input is a number and if it exists in the database
  HAVE_SERVICE=$($PSQL "SELECT name FROM services WHERE service_id = $SERVICE_ID_SELECTED")

  # If not found
  if [[ -z $HAVE_SERVICE ]]
  then
    # Send them back to the menu with an error message
    SERVICES_MENU "I could not find that service. What would you like today?"
  else
    # Proceed to the next part of the script (getting phone number, etc.)
    echo -e "\nYou selected $HAVE_SERVICE."

  # 1. Get Phone Number
  echo -e "\nWhat's your phone number?"
  read CUSTOMER_PHONE

  # 2. Check if customer exists
  CUSTOMER_NAME=$($PSQL "SELECT name FROM customers WHERE phone = '$CUSTOMER_PHONE'")

  # 3. If not found, get name and insert into database
  if [[ -z $CUSTOMER_NAME ]]
  then
    echo -e "\nI don't have a record for that phone number, what's your name?"
    read CUSTOMER_NAME
    
    # Insert new customer
    INSERT_CUSTOMER_RESULT=$($PSQL "INSERT INTO customers(name, phone) VALUES('$CUSTOMER_NAME', '$CUSTOMER_PHONE')")
  fi

  # 4. Get the customer_id (whether they were new or existing)
  CUSTOMER_ID=$($PSQL "SELECT customer_id FROM customers WHERE phone = '$CUSTOMER_PHONE'")

  # 5. Get Appointment Time
  # We format the prompt to include the service and name for a better UX
  SERVICE_NAME_SELECTED=$($PSQL "SELECT name FROM services WHERE service_id = $SERVICE_ID_SELECTED")
  
  echo -e "\nWhat time would you like your $(echo $SERVICE_NAME_SELECTED | sed -r 's/^ *| *$//g'), $(echo $CUSTOMER_NAME | sed -r 's/^ *| *$//g')?"
  read SERVICE_TIME

  # 6. Final Step: Insert the appointment
  INSERT_APPOINTMENT_RESULT=$($PSQL "INSERT INTO appointments(customer_id, service_id, time) VALUES($CUSTOMER_ID, $SERVICE_ID_SELECTED, '$SERVICE_TIME')")
  # Get the service name for the final message
SERVICE_NAME=$($PSQL "SELECT name FROM services WHERE service_id = $SERVICE_ID_SELECTED")

# Format the final message
# Note: the 'sed' part trims leading/trailing whitespace which psql often adds
CLEAN_SERVICE=$(echo $SERVICE_NAME | sed -r 's/^ *| *$//g')
CLEAN_NAME=$(echo $CUSTOMER_NAME | sed -r 's/^ *| *$//g')
CLEAN_TIME=$(echo $SERVICE_TIME | sed -r 's/^ *| *$//g')

echo -e "\nI have put you down for a $CLEAN_SERVICE at $CLEAN_TIME, $CLEAN_NAME."

# The script will naturally finish here, but you can add an explicit exit 
exit
  
  fi
}

# Call the function for the first time to start the program
SERVICES_MENU