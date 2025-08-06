#!/bin/bash

PSQL="psql -X --username=lint --dbname=transactions --tuples-only -c"

sed -e 's/*/ /g' -e 's/,,/,**,/g' -e 's/,$/,**/g' -e "s/'//g" -e 's/[[:space:]]\+/ /g' raw_c1_transactions.csv > formatted_transactions.csv

tail -n +2 formatted_transactions.csv | while IFS=',' read TRANS_DATE POST_DATE CARD_NUM DESC CAT DEBIT CREDIT
do
	echo 'Checking if payment or transaction'
	if [[ $DEBIT == '**' ]]
	then
		echo 'Getting card Payment'
		INSERT_PAYMENT=$($PSQL "INSERT INTO payments(transaction_date, posted_date, payment_amount) VALUES('$TRANS_DATE', '$POST_DATE', $CREDIT)")
		if [[ $INSERT_PAYMENT == 'INSERT 0 1' ]]
		then
			echo 'INSERT PAYMENT SUCCESSFUL'
		else
			echo -e "\nINSERT PAYMENT FAILED\n"
		fi
	else
		echo 'Getting store details...'
		STORE_NAME=$($PSQL "SELECT store_name FROM store_details WHERE store_name = '$DESC'")

		if [[ -z $STORE_NAME ]]
		then
			INSERT_STORE_DETAILS=$($PSQL "INSERT INTO store_details(store_name, card_number) VALUES('$DESC', '$CARD_NUM')")
			if [[ $INSERT_STORE_DETAILS == 'INSERT 0 1' ]]
			then
				echo "INSERT STORE DETAILS SUCCESFUL"
			else 
				echo -e "\nINSERT STORE DETAILS FAILED\n"
			fi
		else
			echo 'Store already in database'
		fi
		
		echo 'Getting transaction details...'
		INSERT_TRANSACTION_DETAILS=$($PSQL "INSERT INTO transaction_details(transaction_date, amount, category, posted_date) VALUES('$TRANS_DATE', $DEBIT, '$CAT', '$POST_DATE')")
		if [[ $INSERT_TRANSACTION_DETAILS == 'INSERT 0 1' ]]
		then
			echo "INSERT TRANSACTION DETAILS SUCCESSFUL"
		else
			echo -e "\nINSERT TRANSACTION DETAILS FAILED\n"
		fi
		
		echo 'Getting store ID'	
		STORE_ID=$($PSQL "SELECT store_id FROM store_details WHERE store_name = '$DESC'")
		if [[ -z $STORE_ID ]]
		then
			echo -e "\nSTORE NOT IN DATABASE\n"
		else
			INSERT_STORE_ID=$($PSQL "UPDATE  transaction_details SET store_id = $STORE_ID WHERE transaction_date = '$TRANS_DATE' AND amount = $DEBIT AND category = '$CAT' AND posted_date = '$POST_DATE'")
			if [[ $INSERT_STORE_ID == "UPDATE 1" ]]
			then
				echo 'INSERT STORE ID SUCCESSFUL'
			else
				echo -e "\nINSERT STORE ID FAILED\n"
			fi
		fi
	fi
done
