
@IsTest
public class RecipeTestDataFactory {

    private static Integer ingredientSequence = 0;
    private static Integer recipeSequence = 0;

    public class FactoryException extends Exception {}

    // METHOD 1:
    // Create ingredients without inserting them.
    public static List<Ingredient__c> buildIngredients(
        Integer ingredientCount
    ) {

        validateCount(ingredientCount, 'Ingredient count');

        List<Ingredient__c> ingredients =
            new List<Ingredient__c>();

        for (Integer i = 0; i < ingredientCount; i++) {

            ingredientSequence++;

            ingredients.add(
                new Ingredient__c(
                    Name = 'Ingredient' + ingredientSequence,
                    Measurement__c = 1,
                    Measurement_Type__c = 'Cups',
                    Notes__c = 'RAD test ingredient'
                )
            );
        }

        return ingredients;
    }

    // METHOD 2:
    // Create and insert ingredients for a recipe.
    public static List<Ingredient__c> createIngredients(
        Id recipeId,
        Integer ingredientCount
    ) {

        if (recipeId == null ||
            recipeId.getSObjectType() != Recipe__c.SObjectType) {

            throw new FactoryException(
                'A valid Recipe Id is required.'
            );
        }

        List<Ingredient__c> ingredients =
            buildIngredients(ingredientCount);

        for (Ingredient__c ingredient : ingredients) {
            ingredient.Recipe__c = recipeId;
        }

        if (!ingredients.isEmpty()) {
            insert ingredients;
        }

        return ingredients;
    }

    // METHOD 3:
    // Create recipes and associated ingredients.
    public static List<Recipe__c> createRecipes(
        Integer recipeCount,
        Integer ingredientsPerRecipe
    ) {

        validateCount(recipeCount, 'Recipe count');

        validateCount(
            ingredientsPerRecipe,
            'Ingredients per recipe'
        );

        List<Recipe__c> recipes = new List<Recipe__c>();

        for (Integer i = 0; i < recipeCount; i++) {

            recipeSequence++;

            recipes.add(
                new Recipe__c(
                    Name = 'Recipe' + recipeSequence,
                    Description__c = 'RAD test recipe',
                    Servings__c = 4,
                    Active_Time__c = 30,
                    Active_Time_Units__c = 'Minutes',
                    Draft__c = true
                )
            );
        }

        if (recipes.isEmpty()) {
            return recipes;
        }

        insert recipes;

        List<Ingredient__c> allIngredients =
            new List<Ingredient__c>();

        for (Recipe__c recipe : recipes) {

            // BONUS: Reuse Method 1.
            List<Ingredient__c> ingredients =
                buildIngredients(ingredientsPerRecipe);

            for (Ingredient__c ingredient : ingredients) {
                ingredient.Recipe__c = recipe.Id;
            }

            allIngredients.addAll(ingredients);
        }

        // Bulk insert outside the loop.
        if (!allIngredients.isEmpty()) {
            insert allIngredients;
        }

        return recipes;
    }

    // Validate the requested record count.
    private static void validateCount(
        Integer count,
        String label
    ) {

        if (count == null || count < 0) {

            throw new FactoryException(
                label + ' must be a nonnegative integer.'
            );
        }
    }
}
