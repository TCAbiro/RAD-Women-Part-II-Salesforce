public inherited sharing class RecipeController {
    // Add an ingredient to the selected recipe.
    @AuraEnabled
    public static void addIngredient(
        String ingredientName, Decimal measurementAmount,
        String measurementType, Id recipeId
    ) {
        if (recipeId == null || String.isBlank(ingredientName) ||
            measurementAmount == null || measurementAmount < 0 ||
            String.isBlank(measurementType)) {
            throw new AuraHandledException('Enter a recipe, ingredient name, nonnegative amount, and measurement type.');
        }

        Ingredient__c ingredient = new Ingredient__c(
            Name = ingredientName.trim(),
            Measurement__c = measurementAmount,
            Measurement_Type__c = measurementType,
            Recipe__c = recipeId
        );
        insert ingredient;
    }

    // Return only the ingredients belonging to the selected recipe.
    @AuraEnabled
    public static List<Ingredient__c> generateGroceryList(Id recipeId) {
        if (recipeId == null) {
            return new List<Ingredient__c>();
        }
        return [
            SELECT Id, Name, Measurement__c, Measurement_Type__c, Notes__c
            FROM Ingredient__c
            WHERE Recipe__c = :recipeId
            ORDER BY Name, Id
        ];
    }

    // Calculate an in-memory preview. Never update the database.
    @AuraEnabled
    public static List<Ingredient__c> scaleRecipeForServings(
        Id recipeId, Decimal desiredServings
    ) {
        if (recipeId == null || desiredServings == null || desiredServings <= 0) {
            throw new AuraHandledException('Select a recipe and enter a positive serving count.');
        }
        List<Recipe__c> recipes = [
            SELECT Id, Servings__c
            FROM Recipe__c
            WHERE Id = :recipeId
            LIMIT 1
        ];
        if (recipes.isEmpty()) {
            throw new AuraHandledException('Recipe not found.');
        }
        Decimal originalServings = recipes[0].Servings__c;
        if (originalServings == null || originalServings <= 0) {
            throw new AuraHandledException('The original recipe must have a positive serving count.');
        }

        List<Ingredient__c> ingredients = generateGroceryList(recipeId);
        for (Ingredient__c ingredient : ingredients) {
            if (ingredient.Measurement__c != null) {
                Decimal scaledAmount = ingredient.Measurement__c * desiredServings;
                ingredient.Measurement__c = scaledAmount.divide(
                    originalServings, 2, System.RoundingMode.HALF_UP
                );
            }
        }
        return ingredients;
    }

    // Existing course methods retained for the supplied recipe list component.
    @AuraEnabled(Cacheable=true)
    public static List<Recipe__c> getAllRecipes() {
        return [
            SELECT
                Id,
                Name,
                Draft__c,
                Active_Time__c,
                Active_Time_Units__c,
                Complexity__c,
                Needs_Review__c,
                Possible_Duplicate__c,
                Season__c
            FROM Recipe__c
            ORDER BY Name
            LIMIT 50
        ];
    }

    @AuraEnabled(Cacheable=true)
    public static List<Recipe__c> searchRecipes(String searchTerm) {
        List<Recipe__c> recipes = new List<Recipe__c>();

        // Return all recipes when no search term
        searchTerm = searchTerm.trim();
        if (searchTerm == '') {
            recipes = getAllRecipes();
        } else {
            // Prepare query parameters
            searchTerm = '%' + searchTerm + '%';

            // Execute search query
            recipes = [
                SELECT
                    Id,
                    Name,
                    Draft__c,
                    Active_Time__c,
                    Active_Time_Units__c,
                    Complexity__c,
                    Needs_Review__c,
                    Possible_Duplicate__c,
                    Season__c
                FROM Recipe__c
                WHERE Name LIKE :searchTerm
                ORDER BY Name
                LIMIT 50
            ];
        }

        System.debug('returning: ' + recipes);
        return recipes;
    }
}
