/*

	CLEANING DATA WITH SQL
	- Using ALTER TABLE to change the sale date to just date format away from datetime

	- populated property address by using self joins. Compared parcel ID to property address
	If Parcel ID is the same but Unique ID is different and the property address is NULL then 
	take the property address from the same Parcel ID and update it to the NULL one

	- broke apart the full address into separate address, city, state columns using SUBSTRING
	and CHARINDEX to split the address at ,

	- broke apart the owner address into separate address, city, state fields using PARSENAME and
	REPLACE to change all , to . so PARSENAME can auto work

	- changed all Y and N to Yes and No in SoldAsVacant field using CASE/WHEN

	- Removed duplicates by using a CTE and window function ROW_NUMBER() OVER PARTITION to make all
	duplicates a row number higher than 1 and then removed all of them

	- Deleting unused columns by ALTER TABLE DROP COLUMN


*/
-- Visualizing data
SELECT
	*
FROM
	PortfolioProject..NashvilleHousing

-- STANDARDIZE DATE FORMAT

SELECT
	SaleDate
FROM
	PortfolioProject..NashvilleHousing

-- Updating an existing header's data type
ALTER TABLE NashvilleHousing
ALTER COLUMN SaleDate DATE;


-- POPULATE PROPERTY ADDRESS DATA


-- self join to compare parcel ID & property address values. If parcel ID 
-- is the same BUT unique ID is different then put the 2nd property addrress
-- into the first table
SELECT
	a.ParcelID,
	a.PropertyAddress,
	b.ParcelID,
	b.PropertyAddress,
	ISNULL(a.PropertyAddress, b.PropertyAddress)
FROM
	PortfolioProject..NashvilleHousing AS a
	JOIN PortfolioProject..NashvilleHousing AS b
	ON a.ParcelID = b.ParcelID
	AND a.[UniqueID ] <> b.[UniqueID ]
WHERE
	a.PropertyAddress IS NULL

-- Updating the first table
UPDATE a
SET PropertyAddress = ISNULL(a.PropertyAddress, b.PropertyAddress)
FROM
	PortfolioProject..NashvilleHousing AS a
	JOIN PortfolioProject..NashvilleHousing AS b
	ON a.ParcelID = b.ParcelID
	AND a.[UniqueID ] <> b.[UniqueID ]
WHERE
	a.PropertyAddress IS NULL


-- Breaking out address into individual columns (address, city, state)


SELECT
	SUBSTRING(PropertyAddress, 1, CHARINDEX(',', PropertyAddress) -1) AS Address,
	SUBSTRING(PropertyAddress, CHARINDEX(',', PropertyAddress) + 1, LEN(PropertyAddress)) As Address
FROM
	PortfolioProject..NashvilleHousing

-- adds the new columns to the table and THEN set them to the correct info
ALTER TABLE NashvilleHousing
ADD PropertySplitAddress NVARCHAR(255);

ALTER TABLE NashvilleHousing
ADD PropertySplitCity NVARCHAR(255);

UPDATE NashvilleHousing
SET PropertySplitAddress = SUBSTRING(PropertyAddress, 1, CHARINDEX(',', PropertyAddress) -1)

UPDATE NashvilleHousing
SET PropertySplitCity = SUBSTRING(PropertyAddress, CHARINDEX(',', PropertyAddress) + 1, LEN(PropertyAddress))




-- Break apart OWNER ADDRESS
SELECT
	*
FROM
	PortfolioProject..NashvilleHousing

SELECT
-- Parses out address, city, state in that order
	PARSENAME(REPLACE(OwnerAddress, ',', '.'), 3),
	PARSENAME(REPLACE(OwnerAddress, ',', '.'), 2),
	PARSENAME(REPLACE(OwnerAddress, ',', '.'), 1)
FROM
	PortfolioProject..NashvilleHousing


ALTER TABLE NashvilleHousing
ADD OwnerSplitAddress NVARCHAR(255);

ALTER TABLE NashvilleHousing
ADD OwnerSplitCity NVARCHAR(255);

ALTER TABLE NashvilleHousing
ADD OwnerSplitState NVARCHAR(255);

UPDATE NashvilleHousing
SET OwnerSplitAddress = PARSENAME(REPLACE(OwnerAddress, ',', '.'), 3)

UPDATE NashvilleHousing
SET OwnerSplitCity = PARSENAME(REPLACE(OwnerAddress, ',', '.'), 2)

UPDATE NashvilleHousing
SET OwnerSplitState = PARSENAME(REPLACE(OwnerAddress, ',', '.'), 1)


-- Change Y/N to Yes and No in "Sold As Vacant" fields

SELECT
	DISTINCT(SoldAsVacant),
	COUNT(SoldAsVacant)
FROM
	PortfolioProject..NashvilleHousing
GROUP BY
	SoldAsVacant
ORDER BY
	2



SELECT
	SoldAsVacant,
	CASE
		WHEN
			SoldAsVacant = 'Y'
		THEN
			'Yes'
		WHEN
			SoldAsVacant = 'N'
		THEN	
			'No'
		ELSE
			SoldAsVacant
		END
FROM
	PortfolioProject..NashvilleHousing


UPDATE NashvilleHousing
SET SoldAsVacant = 	
	CASE
		WHEN
			SoldAsVacant = 'Y'
		THEN
			'Yes'
		WHEN
			SoldAsVacant = 'N'
		THEN	
			'No'
		ELSE
			SoldAsVacant
		END


-- REMOVE DUPLICATES

WITH FindDupsCTE As(
	SELECT
		*,
		ROW_NUMBER() OVER(
		PARTITION BY
			ParcelID,
			PropertyAddress,
			SalePrice,
			SaleDate,
			LegalReference
			ORDER BY
				UniqueID
			) AS row_num
	FROM
		PortfolioProject..NashvilleHousing
	)

DELETE
FROM
	FindDupsCTE
WHERE
	row_num > 1



-- Delete unused columns

SELECT
	*
FROM
	PortfolioProject..NashvilleHousing

ALTER TABLE PortfolioProject..NashvilleHousing
DROP COLUMN OwnerAddress, TaxDistrict, PropertyAddress, SaleDateConverted

ALTER TABLE PortfolioProject..NashvilleHousing
DROP COLUMN SaleDateConverted
