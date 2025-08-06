#!/bin/bash
PSQL="psql -X --username=lint --dbname=transactions --tuples-only -A -c"

TRANSACTION_APP() {
	#print arguments given on function call
	if [[ $1 ]]
	then
		echo $1
	fi

	#display selection menu
	echo -e "\n~~Welcome to your transactions app~~\nWhat would you like to do?\n"
	echo -e "1) View your transactions\n2) View sums of transactions\n3) View stores\n4) Add a transaction\n5) Remove transactions\n6) Add a store\n7) Remove a store"

	#read and accept selection
	read SELECTION
	case $SELECTION in
		1) VIEW_TRANSACTIONS ;;
		2) VIEW_SUMS ;;
		3) VIEW_ALL_STORES ;;
		4) ADD_TRANSACTION ;;
		5) REMOVE_TRANSACTION ;;
		6) ADD_STORE ;;
		7) REMOVE_STORE ;;
		*) TRANSACTION_APP "INVALID OPTION" ;;
	esac
}

#function to add transaction to database
ADD_TRANSACTION() {
	if [[ -n "$1" && -n "$2" && -n "$3" ]]
	then
		STORES=$($PSQL "SELECT store_name, store_id FROM store_details")
		echo "$STORES" | while IFS="|" read NAME ID
		do
			echo -e "$ID: $NAME"
		done
		echo -e "\nSelect the store ID where this transaction was made"
		read ID_SELECT
		INSERT_TRANSACTION=$($PSQL "INSERT INTO transaction_details(transaction_date, amount, category, store_id) VALUES('$1', $2, '$3', $ID_SELECT)")
		if [[ $INSERT_TRANSACTION == 'INSERT 0 1' ]]
		then
			echo -e "\nTransaction added to table"
		else
			echo -e "\nERROR\n"
		fi
	else
		#read transaction details
		echo -e "\nEnter date, amount and category in this format: 2025-01-31 23.99 food"
		read DATE AMOUNT CATEGORY
		echo -e "\nWhat store is this purchase from(ID)?"
		STORES=$($PSQL "SELECT store_name, store_id FROM store_details")
		echo "$STORES" | while IFS="|" read NAME ID
		do
			echo -e "$ID: $NAME"
		done
		read ID_SELECTION
		#insert transaction details into transaction_details table in transaction database
		INSERT_TRANSACTION=$($PSQL "INSERT INTO transaction_details(amount, transaction_date, category, store_id) VALUES($AMOUNT, '$DATE', '$CATEGORY', $ID_SELECTION)")
		if [[ $INSERT_TRANSACTION == "INSERT 0 1" ]]
		then
			echo -e "\nTransaction added to table\n"
		else
			echo -e "\nERROR\n"
		fi
	fi

	echo -e "\nEnter date, amount, and category or press enter to quit"
	read DATE AMOUNT CAT
	if [[ -z $DATE ]]
	then
		TRANSACTION_APP
	else
		ADD_TRANSACTION $DATE $AMOUNT $CAT
	fi
}

REMOVE_TRANSACTION() {
	echo -e "\nHow would you like to remove this transaction?"
	echo -e "\n1) Remove single transaction by ID\n2) Remove all transactions on date\n3) Remove all transactions in category"
	read REMOVAL_SELECTION
	case $REMOVAL_SELECTION in
		1) REMOVE_SINGLE ;;
		2) REMOVE_BY_DATE ;;
		3) REMOVE_BY_CATEGORY ;;
		*) REMOVE_TRANSACTION "INVALID OPTION" ;;
	esac
}

VIEW_SUMS() {
	echo -e "1) View sum of transactions on specific date\n2) View sum of transactions for category\n3) View sum of transactions from store\n4) Back"
	read SUM_SELECTION
	case $SUM_SELECTION in
		1) DATE_SUM ;;
		2) CAT_SUM ;;
		3) STORE_SUM ;;
		4) TRANSACTION_APP ;;
		*) VIEW_SUMS ;;
	esac
}

DATE_SUM() {
	if [[ $1 ]]
	then
		SUM_ON_DATE=$($PSQL "SELECT SUM(amount) FROM transaction_details WHERE transaction_date = '$1'")
		echo "$SUM_ON_DATE" | while read SUM
		do
			if [[ -z $SUM ]]
			then
				echo -e "\nThere are no transactions from $1"
			else
				echo -e "\n\$$SUM was spent on $1"
			fi
		done
	else
		echo 'What date would you like to view total money spent from (2024-01-31)?'
		read DATE_SELECTED
		SUM_ON_DATE=$($PSQL "SELECT SUM(amount) FROM transaction_details WHERE transaction_date = '$DATE_SELECTED'")
		echo "$SUM_ON_DATE" | while read SUM
		do
			if [[ -z $SUM ]]
			then
				echo -e "\nThere are no transactions from $DATE_SELECTED"
			else
				echo -e "\$$SUM was spent on $DATE_SELECTED"
			fi
		done
	fi

	echo -e "\nEnter another date to see sums or press enter to exit"
	read NEXT
	if [[ -z $NEXT ]]
	then
		TRANSACTION_APP
	else
		DATE_SUM $NEXT
	fi
}

CAT_SUM() {
	if [[ $1 ]]
	then
		CAT_SUM=$($PSQL "SELECT SUM(amount) FROM transaction_details WHERE category ILIKE '%$1%'")
		echo "$CAT_SUM" | while read SUM
		do
			if [[ -z $SUM ]]
			then
				echo -e "\nThere are no transactions for $1"
			else
				echo -e "\n\$$SUM has been spent on $1"
			fi
		done
	else
		echo -e "\nWhat category would you like to view transactions in?\n~~List of categories~~\n"
		ALL_CATEGORIES=$($PSQL "SELECT DISTINCT category FROM transaction_details")
		echo "$ALL_CATEGORIES" | while read CAT
		do
			echo $CAT
		done
		read SELECTED_CAT
		CAT_SUM=$($PSQL "SELECT SUM(amount) FROM transaction_details WHERE category ILIKE '%$SELECTED_CAT%'")
		echo "$CAT_SUM" | while read SUM
		do
			if [[ -z $SUM ]]
			then
				echo -e "\nThere are no transactions for $SELECTED_CAT"
			else
				echo -e "\n\$$SUM was spent on $SELECTED_CAT"
			fi
		done
	fi

	echo -e "\nEnter another category or press enter to exit"
	read NEXT
	if [[ -z $NEXT ]]
	then
		TRANSACTION_APP
	else
		CAT_SUM $NEXT
	fi	
}

STORE_SUM() {
	if [[ $1 ]]
	then
		STORE_SUM=$($PSQL "SELECT SUM(t.amount) FROM transaction_details t FULL JOIN store_details s ON t.store_id = s.store_id WHERE s.store_name ILIKE '%$1%'") 
		echo "$STORE_SUM" | while read SUM
		do
			if [[ -z $SUM ]]
			then
				echo -e "\nThere are no transactions from $1"
			else
				echo -e "\n\$$SUM has been spent at $1"
			fi
		done
	else
		echo -e "\nWhat store would you like to see the total spent?\n~~List of stores~~\n"
		LIST_OF_STORES=$($PSQL "SELECT DISTINCT store_name FROM store_details")
		echo "$LIST_OF_STORES" | while read STORE
		do
			echo $STORE
		done
		read SELECTED_STORE
		STORE_SUM=$($PSQL "SELECT SUM(t.amount) FROM transaction_details t FULL JOIN store_details s ON t.store_id = s.store_id WHERE s.store_name ILIKE '%$SELECTED_STORE%'")
		echo "$STORE_SUM" | while read SUM
		do
			if [[ -z $SUM ]]
			then
				echo -e "\nThere are no transactions from $SELECTED_STORE"
			else
				echo -e "\n\$$SUM has been spent at $SELECTED_STORE"
			fi
		done
	fi
	echo -e "\nEnter another store name or press enter to quit.\n"
	read NEXT
	if [[ -z $NEXT ]]
	then
		TRANSACTION_APP
	else
		STORE_SUM $NEXT
	fi
}

REMOVE_BY_DATE() {
	if [[ $1 ]]
	then
		echo -e "\nThe following transactions will be deleted."
		CHECK_DATE=$($PSQL "SELECT * FROM transaction_details WHERE transaction_date = '$1'")
		if [[ -z $CHECK_DATE ]]
		then
			echo -e "\nThere are no transactions on $1"
		else
			echo "$CHECK_DATE" | while IFS="|" read TRANS_ID AMOUNT TRANS_DATE CAT STORE_ID POST_DATE
			do
				echo "Date: $TRANS_DATE - Amount: \$$AMOUNT - Category: $CAT"
			done
			echo -e "\nContinue(y/n)?"
			read NEXT
			if [[ $NEXT == 'y' ]]
			then
				DELETE_DATE=$($PSQL "DELETE FROM transaction_details WHERE transaction_date = '$1'")
				if [[ $DELETE_DATE == DELETE* ]]
				then
					echo -e "\nTransactions on $1 have been deleted."
				else
					echo -e "\nERROR\n"
				fi
			else
				echo -e "\nCancelled"
				REMOVE_BY_DATE
			fi
		fi
	else
		echo -e "\nWhat date would you like to delete transactions on? (2025-01-31)"
		read SELECTED_DATE

		#check for transactions on date
		CHECK_DATE=$($PSQL "SELECT * FROM transaction_details WHERE transaction_date = '$SELECTED_DATE'")
		if [[ -z $CHECK_DATE ]]
		then
			echo -e "\nThere are no transactions on this date."
		else
			#Warning for deletions
			echo -e "\nThe following transactions will be deleted."
			echo "$CHECK_DATE" | while IFS="|" read TRANS_ID AMOUNT TRANS_DATE CAT STORE_ID POST_DATE
			do
				echo "Date: $TRANS_DATE - Amount: \$$AMOUNT - Category: $CAT"
			done
			echo -e "\nContinue(y/n)?"
			read NEXT
			if [[ $NEXT == 'y' ]]
			then
				#delete transactions on date
				DELETE_DATES=$($PSQL "DELETE FROM transaction_details WHERE transaction_date = '$SELECTED_DATE'")
				if [[ $DELETE_DATES == DELETE* ]]
				then
					echo -e "\nTransactions from $SELECTED_DATE deleted"
				else
					echo -e "\nERROR\n"
					REMOVE_BY_DATE
				fi
			else
				echo -e "\nCancelled"
			fi
		fi
	fi

	echo -e "\nEnter another date to remove a transaction or press enter to exit"
	read NEXT
	if [[ -z $NEXT ]]
	then
		TRANSACTION_APP
	else
		REMOVE_BY_DATE $NEXT
	fi
}

REMOVE_BY_CATEGORY() {
	#show all categories in table
	echo -e "\nWhat is the category for transactions you would like to delete?"
	ALL_CATEGORIES=$($PSQL "SELECT DISTINCT category FROM transaction_details")
	echo -e "\n~~Categories~~"
	echo "$ALL_CATEGORIES" | while read CAT
	do
		echo $CAT
	done
	if [[ $1 ]]
	then
		DELETE_TRANSACTIONS=$($PSQL "SELECT transaction_date, amount, category FROM transaction_details WHERE category ILIKE '%$1%'")
		if [[ -z $DELETE_TRANSACTIONS ]]
		then
			echo -e "\nThere are no transactions for $1"
		else
			echo -e "\nThe following transactions will be deleted"
			echo "$DELETE_TRANSACTIONS" | while IFS="|" read TRANS_DATE AMOUNT CAT
			do
				echo -e "Date: $TRANS_DATE - Amount: \$$AMOUNT - Category: $CAT"
			done
			echo -e "\nContinue(y/n)?"
			read NEXT
			if [[ $NEXT == 'y' ]]
			then
				DELETE=$($PSQL "DELETE FROM transaction_details WHERE transactions_date ILIKE '%$1%'")
				if [[ $DELETE == DELETE* ]]
				then
					echo -e "\nTransactions for $1 have been deleted"
				else
					echo -e "\nERROR\n"
				fi
			else
				echo -e "\nCancelled"
				REMOVE_BY_CATEGORY
			fi
		fi
	else
		read SELECTED_CATEGORY
		DELETE_TRANSACTIONS=$($PSQL "SELECT transaction_date, amount, category FROM transaction_details WHERE category ILIKE '%$SELECTED_CATEGORY%'")
		if [[ -z $DELETE_TRANSACTIONS ]]
		then
			echo -e "\nThere are no transactions in that category."
			REMOVE_BY_CATEGORY
		else
			#warning for deletions
			echo -e "\nThe following transactions will be deleted."
			echo "$DELETE_TRANSACTIONS" | while IFS="|" read TRANS_DATE AMOUNT CAT
			do
				echo -e "Date: $TRANS_DATE - Amount: \$$AMOUNT - Category: $CAT"
			done
			echo -e "\nContinue(y/n)?"
			read NEXT
			if [[ $NEXT == 'y' ]]
			then
				DELETE=$($PSQL "DELETE FROM transaction_details WHERE category ILIKE '%$SELECTED_CATEGORY%'")
				if [[ $DELETE == DELETE* ]]
				then
					echo -e "\nTransactions for $SELECTED_CATEGORY have been deleted."
				else
					echo -e "\nERROR\n"
					REMOVE_BY_DATE
				fi
			else
				echo -e "\nCancelled"
			fi
		fi
	fi

	echo -e "\nEnter another category or press enter to quit"
	read NEXT
	if [[ -z $NEXT ]]
	then
		TRANSACTION_APP
	else
		REMOVE_BY_CATEGORY $NEXT
	fi
}

REMOVE_SINGLE() {
	echo -e "\n~~Transaction list~~\n"
	ALL_TRANSACTIONS=$($PSQL "SELECT transaction_id, amount, transaction_date, category FROM transaction_details ORDER BY transaction_date DESC")
	echo "$ALL_TRANSACTIONS" | while IFS="|" read TRANS_ID AMOUNT DATE CAT
	do
		echo -e "$TRANS_ID - $DATE - \$$AMOUNT - $CAT"
	done
	if [[ $1 ]]
	then
		echo -e "\nThe following transaction will be deleted"
		SELECT_TRANSACTIONS=$($PSQL "SELECT transaction_date, amount, category FROM transaction_details WHERE transaction_id = $1")
		echo "$SELECT_TRANSACTIONS" | while IFS="|" read DATE AMOUNT CAT
		do
			echo -e "Date: $DATE - Amount: \$$AMOUNT - Category: $CAT"
		done
		echo -e "Continue? (y/n)"
		read CONTINUE
		if [[ $CONTINUE == 'y' ]]
		then
			DELETE=$($PSQL "DELETE FROM transaction_details WHERE transaction_id = $1")
			if [[ $DELETE == DELETE* ]]
			then
				echo -e "\nTransaction deleted"
			else
				echo -e "\nERROR\n"
			fi
		else
			echo -e "\nCancelled"
		fi
	else
		echo -e "\nEnter the ID of the transaction you would like to delete."
		read SELECTED_ID
		SELECTED_TRANSACTION=$($PSQL "SELECT transaction_date, amount, category FROM transaction_details WHERE transaction_id = $SELECTED_ID")
		if [[ -z $SELECTED_TRANSACTION ]]
		then
			echo -e "\nThere are no transactions with that ID"
			REMOVE_SINGLE
		else
			echo -e "\nThe following transaction will be deleted."
			echo "$SELECTED_TRANSACTION" | while IFS="|" read DATE AMOUNT CAT
			do
				echo -e "Date: $DATE - Amount: \$$AMOUNT - Category: $CAT"
			done
			echo -e "\nContinue(y/n)?"
			read CONTINUE
			if [[ $CONTINUE == 'y' ]]
			then
				DELETE_TRANSACTION=$($PSQL "DELETE FROM transaction_details WHERE transaction_id = $SELECTED_ID")
				if [[ $DELETE_TRANSACTION == DELETE* ]]
				then
					echo -e "\nTransaction deleted"
				else
					echo -e "\nERROR\n"
				fi
			else
				echo -e "\nCancelled"
			fi
		fi
	fi

	echo -e "\nEnter another ID or press enter to quit"
	read NEXT
	if [[ -z $NEXT ]]
	then
		TRANSACTION_APP
	else
		REMOVE_SINGLE $NEXT
	fi
}

VIEW_TRANSACTIONS() {
	echo -e "\nHow would you like to view your transactions?\n1) View all\n2) By category\n3) By date"
	read VIEW_SELECTION
	case $VIEW_SELECTION in
		1) VIEW_ALL_TRANSACTIONS ;;
		2) VIEW_BY_CATEGORY ;;
		3) VIEW_BY_DATE ;;
		*) VIEW_TRANSACTIONS ;;
	esac
}

VIEW_BY_DATE() {
	if [[ $1 ]]
	then
		TRANSACTIONS_ON_DATE=$($PSQL "SELECT transaction_date, amount, category FROM transaction_details WHERE transaction_date = '$1'")
		if [[ -z $TRANSACTIONS_ON_DATE ]]
		then
			echo -e "\nThere are no stored transactions on $1\n"
		else
			echo "$TRANSACTIONS_ON_DATE" | while IFS="|" read TRANS_DATE AMOUNT CAT
			do
				echo -e "Date: $TRANS_DATE - Amount: \$$AMOUNT - Category: $CAT"
			done
		fi
	else
		echo -e "\nWhat date would you like to view transactions from? (2024-01-31)"
		read SELECTED_DATE
		TRANSACTIONS_ON_DATE=$($PSQL "SELECT transaction_date, amount, category FROM transaction_details WHERE transaction_date = '$SELECTED_DATE'")
		if [[ -z $TRANSACTIONS_ON_DATE ]]
		then
			echo -e "\nThere are no stored transactions on $SELECTED_DATE\n"
		else
			echo "$TRANSACTIONS_ON_DATE" | while IFS="|" read DATE AMOUNT CAT
			do
				echo "Date: $DATE - Amount: \$$AMOUNT - Category: $CAT"
			done
		fi
	fi
	echo -e "\nEnter another date or press enter to quit"
	read NEXT
	if [[ -z $NEXT ]]
	then
		TRANSACTION_APP
	else
		VIEW_BY_DATE $NEXT
	fi
}

VIEW_BY_CATEGORY() {
	if [[ $1 ]]
	then
		SELECTED_CATEGORY=$($PSQL "SELECT transaction_date, amount, category FROM transaction_details WHERE category ILIKE '%$1%'")
		if [[ -z $SELECTED_CATEGORY ]]
		then
			echo -e "\nThere are no transactions for $1"
		else
			echo "$SELECTED_CATEGORY" | while IFS="|" read DATE AMOUNT CAT
			do
				echo -e "Date: $DATE - Amount: \$$AMOUNT - Category: $CAT"
			done
		fi
	else
		echo -e "\nWhat is the category of transactions you would like to view?"
		ALL_CATEGORIES=$($PSQL "SELECT DISTINCT category FROM transaction_details")
		echo -e "\n~~Categories~~\n"
		echo "$ALL_CATEGORIES" | while read CAT
		do
			echo $CAT
		done
		read SELECTED_CATEGORY
		TRANSACTIONS_BY_CATEGORY=$($PSQL "SELECT transaction_date, amount, category FROM transaction_details WHERE category ILIKE '%$SELECTED_CATEGORY%'")
		if [[ -z $TRANSACTIONS_BY_CATEGORY ]]
		then
			echo -e "\nThere are no stored transactions for $SELECTED_CATEGORY\n"
			TRANSACTION_APP
		else
			echo "$TRANSACTIONS_BY_CATEGORY" | while IFS="|" read DATE AMOUNT CAT
			do
				echo "Date: $DATE - Amount: \$$AMOUNT - Category: $CAT"
			done
		fi
	fi

	echo -e "\nEnter another category or press enter to quit"
	read NEXT
	if [[ -z $NEXT ]]
	then
		TRANSACTION_APP
	else
		VIEW_BY_CATEGORY $NEXT
	fi
}



VIEW_ALL_TRANSACTIONS() {
	ALL_TRANSACTIONS=$($PSQL "SELECT t.transaction_id, t.amount, t.transaction_date, t.category, s.store_name FROM transaction_details t INNER JOIN store_details s ON t.store_id = s.store_id")
	if [[ -z $ALL_TRANSACTIONS ]]
	then
		echo -e "\nThere are no stored transactions\n"
		TRANSACTION_APP
	else
		echo "$ALL_TRANSACTIONS" | while IFS="|" read TRANS_ID AMOUNT TRANS_DATE CAT STORE_NAME
		do
			echo "Transaction_id: $TRANS_ID - Transaction Date: $TRANS_DATE - Amount: $AMOUNT - Store name: $STORE_NAME - Category: $CAT"
		done
	fi
	TRANSACTION_APP
}

ADD_STORE() {
	echo -e "\nPlease enter the name of the store you would like to add."
	read NAME
	INSERT_STORE=$($PSQL "INSERT INTO store_details(store_name) VALUES('$NAME')")
	if [[ $INSERT_STORE == 'INSERT 0 1' ]]
	then
		echo -e "\n$NAME has been added\n"
		echo -e "\nWould you like to add another store(y/n)?"
		read NEXT
		if [[ $NEXT == 'y' ]]
		then
			ADD_STORE
		else
			TRANSACTION_APP
		fi
	else
		echo -e "\nERROR\n"
		ADD_STORE
	fi
}

VIEW_ALL_STORES() {
	echo -e "\nHere is a list of all stores in database"
	STORES=$($PSQL "SELECT store_name, store_id FROM store_details")
	echo "$STORES" | while IFS="|" read NAME ID
	do
		echo $ID - $NAME
	done
	TRANSACTION_APP
}

REMOVE_STORE() {
	echo -e "\nEnter the ID of the store you would like to remove"
	STORES=$($PSQL "SELECT store_name, store_id FROM store_details")
	echo "$STORES" | while IFS="|" read NAME ID
	do
		echo $ID - $NAME
	done
	read SELECTED_ID
	REMOVE=$($PSQL "DELETE FROM store_details WHERE store_id = $SELECTED_ID")
	if [[ $REMOVE == DELETE* ]]
	then
		echo -e "\nStore has been deleted\nWould you like to delete another store(y/n)?"
		read NEXT
		if [[ $NEXT == 'y' ]]
		then
			REMOVE_STORE
		else
			TRANSACTION_APP
		fi
	fi
}

TRANSACTION_APP
