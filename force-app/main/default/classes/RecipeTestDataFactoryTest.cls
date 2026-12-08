
@IsTest
private class RecipeTestDataFactoryTest {

    // TEST 1: Create ingredients without inserting them.
    @IsTest
    static void testBuildIngredients() {

        Test.startTest();

        Integer dmlBefore = Limits.getDmlStatements();

        List<Ingredient__c> ingredients =
            RecipeTestDataFactory.buildIngredients(5);

        System.assertEquals(
            dmlBefore,
            Limits.getDmlStatements(),
            'No DML should be performed.'
        );

        Test.stopTest();

        System.assertEquals(5, ingredients.size());

        Set<String> ingredientNames = new Set<String>();

        for (Ingredient__c ingredient : ingredients) {

            System.assertEquals(null, ingredient.Id);

            ingredientNames.add(ingredient.Name);
        }

        System.assertEquals(5, ingredientNames.size());
    }

    // TEST 2: Create and insert ingredients.
    @IsTest
    static void testCreateIngredients() {

        List<Recipe__c> recipes =
            RecipeTestDataFactory.createRecipes(1, 0);

        Id recipeId = recipes[0].Id;

        Test.startTest();

        List<Ingredient__c> ingredients =
            RecipeTestDataFactory.createIngredients(
                recipeId, 5
            );

        Test.stopTest();

        System.assertEquals(5, ingredients.size());

        for (Ingredient__c ingredient : ingredients) {

            System.assertNotEquals(null, ingredient.Id);

            System.assertEquals(
                recipeId,
                ingredient.Recipe__c
            );
        }

        Integer ingredientCount = [
            SELECT COUNT()
            FROM Ingredient__c
            WHERE Recipe__c = :recipeId
        ];

        System.assertEquals(5, ingredientCount);
    }

    // TEST 3: Create recipes with child ingredients.
    @IsTest
    static void testCreateRecipes() {

        Test.startTest();

        List<Recipe__c> recipes =
            RecipeTestDataFactory.createRecipes(3, 4);

        Test.stopTest();

        System.assertEquals(3, recipes.size());

        Set<Id> recipeIds =
            new Map<Id, Recipe__c>(recipes).keySet();

        List<Recipe__c> savedRecipes = [
            SELECT Id,
                   Name,
                   (SELECT Id, Name FROM Ingredients__r)
            FROM Recipe__c
            WHERE Id IN :recipeIds
        ];

        System.assertEquals(3, savedRecipes.size());

        for (Recipe__c recipe : savedRecipes) {

            System.assertEquals(
                4,
                recipe.Ingredients__r.size()
            );
        }

        Integer ingredientCount = [
            SELECT COUNT()
            FROM Ingredient__c
            WHERE Recipe__c IN :recipeIds
        ];

        System.assertEquals(12, ingredientCount);
    }

    // TEST 4: Verify exception handling.
    @IsTest
    static void testInvalidCount() {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {

            RecipeTestDataFactory.createRecipes(2, -1);

        } catch (
            RecipeTestDataFactory.FactoryException e
        ) {

            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown,
            'Negative counts must be rejected.'
        );
    }
}
